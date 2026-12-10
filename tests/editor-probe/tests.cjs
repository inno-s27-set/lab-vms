const assert = require('node:assert/strict');
const fs = require('node:fs');
const {stripVTControlCharacters} = require('node:util');
const vscode = require('vscode');
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

const TERMINAL_COMMAND_TIMEOUT_MS = 180_000;

async function checkTerminal(root, expectedArch, requireCompose, observations, save, within) {
  const output = vscode.Uri.joinPath(root, '.editor-terminal-probe');
  await within(vscode.workspace.fs.delete(output), 'Remove previous terminal marker').catch(error => {
    if (error.code !== 'FileNotFound') throw error;
  });

  const terminalCreatedAt = Date.now();
  const terminal = vscode.window.createTerminal({name: 'Course VM probe', cwd: root});
  const listeners = [];
  let closeTerminal;
  const closed = new Promise((_, reject) => {
    closeTerminal = reject;
  });
  // Keep the probe's own report when the terminal closes, and never let the
  // rejection surface after another signal has already settled the race.
  closed.catch(() => {});
  const listen = listener => {
    listeners.push(listener);
    return listener;
  };
  listen(vscode.window.onDidCloseTerminal(closedTerminal => {
    if (closedTerminal !== terminal) return;
    observations.terminalExit = terminal.exitStatus;
    closeTerminal(new Error('Integrated terminal closed during the probe'));
  }));
  let commandOutput = '';
  try {
    const ready = new Promise(resolve => {
      listen(vscode.window.onDidChangeTerminalShellIntegration(event => {
        if (event.terminal === terminal) resolve(event.shellIntegration);
      }));
      if (terminal.shellIntegration) resolve(terminal.shellIntegration);
    });
    terminal.show();
    save({stage: 'waiting-for-terminal-shell', composeRequired: requireCompose});
    const integration = await within(Promise.race([ready, closed]), 'Integrated terminal shell integration', 180_000);
    observations.terminalShellIntegrationReadySeconds = (Date.now() - terminalCreatedAt) / 1000;

    const terminalCheck = requireCompose
      ? 'import platform, subprocess; '
        + 'services=subprocess.check_output(["docker", "compose", "ps", "--status", "running", "--services"], text=True).splitlines(); '
        + 'assert set(services) == {"app", "caddy", "postgres", "openobserve"}, services; '
        + 'print("editor-terminal-ok", platform.machine(), "compose-ok")'
      : 'import platform; print("editor-terminal-ok", platform.machine())';
    const workspace = "'" + root.path.replaceAll("'", "'\\''") + "'";
    const command = `pwd && test "$PWD" = ${workspace} && python3 -c '${terminalCheck}' > .editor-terminal-probe`;
    const expected = `editor-terminal-ok ${expectedArch}${requireCompose ? ' compose-ok' : ''}`;
    const dispatchAttempts = [];
    observations.terminalDispatchAttempts = dispatchAttempts;
    const dispatch = mode => {
      let execution;
      const finished = new Promise(resolve => {
        listen(vscode.window.onDidEndTerminalShellExecution(event => {
          if (event.terminal === terminal && event.execution === execution) resolve(event.exitCode);
        }));
      });
      execution = integration.executeCommand(command);
      const capture = (async () => {
        for await (const chunk of execution.read()) commandOutput = (commandOutput + chunk).slice(-4096);
      })();
      dispatchAttempts.push({mode, atSeconds: (Date.now() - terminalCreatedAt) / 1000});
      return {finished, capture};
    };
    const readMarker = () => within(vscode.workspace.fs.readFile(output), 'Read terminal marker', 10_000)
      .then(buffer => Buffer.from(buffer).toString().trim());
    // Poll for the expected marker content rather than mere existence: a
    // reported completion can precede the queued command's marker write, and
    // the redirection creates an empty file before python3 runs. In the
    // fallback path a dispatch can also be lost entirely (run 48534643908:
    // the bracketed paste never reached zsh, the output stream ended empty,
    // and no marker appeared in 180 s), so after a grace period first submit
    // any queued line with a bare Enter, then re-dispatch once through shell
    // integration. The check command only reads state, so a duplicate
    // dispatch writing the same marker is harmless.
    const pollMarker = async (budgetMs, allowRetry) => {
      const deadline = Date.now() + budgetMs;
      const pollStarted = Date.now();
      let submittedQueuedLine = false;
      let redispatched = false;
      let polls = 0;
      let lastContent = '';
      for (;;) {
        polls += 1;
        let error = null;
        try {
          lastContent = await readMarker();
          if (lastContent === expected) return lastContent;
        } catch (readError) {
          error = readError;
          lastContent = '';
        }
        if (Date.now() >= deadline) {
          if (error) throw error;
          return lastContent;
        }
        const elapsed = Date.now() - pollStarted;
        if (allowRetry && !submittedQueuedLine && elapsed >= 10_000) {
          submittedQueuedLine = true;
          dispatchAttempts.push({mode: 'sendText-enter', atSeconds: (Date.now() - terminalCreatedAt) / 1000});
          terminal.sendText('', true);
        } else if (allowRetry && !redispatched && elapsed >= 30_000) {
          redispatched = true;
          const retry = dispatch('shellIntegration-retry');
          retry.capture.catch(captureError => {
            observations.terminalRetryCaptureError = String(captureError);
          });
          retry.finished.then(code => {
            observations.terminalRetryExitCode = code ?? null;
          });
        }
        save({stage: 'waiting-for-terminal-marker', ...(error ? {lastError: String(error)} : {}),
          terminalOutput: stripVTControlCharacters(commandOutput).trim(),
          terminalMarkerPolls: polls});
        await delay(1000);
      }
    };
    const first = dispatch('shellIntegration');
    save({stage: 'waiting-for-terminal-command', terminalCommandTimeoutMs: TERMINAL_COMMAND_TIMEOUT_MS,
      terminalCommand: command, terminalDispatchAttempts: dispatchAttempts});
    let exitCode;
    let marker;
    try {
      // The exit event is the primary signal.
      exitCode = await within(Promise.race([Promise.race([first.finished, first.capture]), closed]),
        'Integrated terminal command completion', TERMINAL_COMMAND_TIMEOUT_MS);
    } catch (error) {
      observations.terminalCompletion = String(error);
      save({stage: 'terminal-command-unreported', stageError: String(error),
        terminalOutput: stripVTControlCharacters(commandOutput).trim()});
    }
    // Shell integration does not always report a command. Zsh delivers the
    // probe's command as a bracketed paste, and its start hook can run before
    // the paste ends, where it is ignored; the end hook can then report the
    // command as ended without a start. The terminal's Enter-to-run setting
    // still runs it, so fall back to the marker the command writes. A
    // reported zero exit can equally precede that write (or be spurious,
    // from an empty execution), so poll for it instead of reading once,
    // with the same lost-dispatch retries inside the shorter budget.
    if (exitCode !== undefined) {
      assert.equal(exitCode, 0, `Integrated terminal command exited with status ${exitCode}`);
      save({stage: 'reading-terminal-marker'});
      marker = await pollMarker(60_000, true);
    } else {
      save({stage: 'waiting-for-terminal-marker'});
      marker = await pollMarker(TERMINAL_COMMAND_TIMEOUT_MS, true);
    }
    observations.terminalCommandExitCode = exitCode ?? null;
    assert.equal(marker, expected, `Integrated terminal marker differed from ${JSON.stringify(expected)}`);
    observations.terminal = true;
    observations.compose = requireCompose;
  } finally {
    observations.terminalOutput = stripVTControlCharacters(commandOutput).trim();
    for (const listener of listeners) listener.dispose();
    terminal.dispose();
  }
}

exports.run = async () => {
  const report = process.env.UNKERNEL_LAB_VSCODE_REPORT || '/tmp/unkernel-lab-vscode/result.json';
  const observations = {};
  const started = Date.now();
  let stage;
  const within = (operation, label, milliseconds = 60_000) => {
    let timer;
    return Promise.race([
      operation,
      new Promise((_, reject) => {
        timer = setTimeout(() => reject(new Error(`${label} timed out after ${milliseconds}ms`)), milliseconds);
      }),
    ]).finally(() => clearTimeout(timer));
  };
  const save = extra => {
    stage = extra.stage;
    fs.writeFileSync(report + '.tmp', JSON.stringify({startedAt: new Date(started).toISOString(),
      seconds: (Date.now() - started) / 1000,
      ...observations, ...extra}, null, 2));
    fs.renameSync(report + '.tmp', report);
  };
  save({stage: 'test-started'});
  try {
    const hoverOnly = process.env.UNKERNEL_LAB_VSCODE_HOVER === '1';
    const course = process.env.UNKERNEL_LAB_VSCODE_COURSE === '1';
    const expectedWorkspace = process.env.UNKERNEL_LAB_VSCODE_WORKSPACE || '/home/student/lab';
    const expectedArch = process.env.UNKERNEL_LAB_VSCODE_ARCH || 'aarch64';
    assert.equal(vscode.env.remoteName, 'ssh-remote');
    const root = vscode.workspace.workspaceFolders?.[0]?.uri;
    assert.equal(root?.scheme, 'vscode-remote');
    if (!hoverOnly) assert.equal(root.path, expectedWorkspace);
    observations.remote = root.toString();
    save({stage: 'remote-workspace'});
    const source = vscode.Uri.joinPath(root, 'app/main.py');
    // A UI extension's test runner can start before the remote provider connects.
    // Require remote file access before exercising editor operations.
    const filesystemTimeout = Number(process.env.UNKERNEL_LAB_VSCODE_FILESYSTEM_TIMEOUT_MS || 180_000);
    assert.ok(Number.isFinite(filesystemTimeout) && filesystemTimeout > 0 && filesystemTimeout <= 3_600_000,
      'Filesystem timeout must be between 1 ms and one hour');
    observations.filesystemTimeoutMs = filesystemTimeout;
    const filesystemDeadline = Date.now() + filesystemTimeout;
    for (;;) {
      try {
        await within(vscode.workspace.fs.stat(source), 'Remote filesystem stat', 10_000);
        break;
      } catch (error) {
        if (Date.now() >= filesystemDeadline) throw error;
        save({stage: 'waiting-for-remote-filesystem', lastError: String(error)});
        await delay(2000);
      }
    }
    observations.filesystemReadySeconds = (Date.now() - started) / 1000;
    save({stage: 'remote-filesystem-ready'});
    const document = await within(vscode.workspace.openTextDocument(source), 'Open remote source');
    assert.equal(document.languageId, 'python');
    save({stage: 'remote-document-opened'});
    await within(vscode.window.showTextDocument(document), 'Show remote document');
    if (hoverOnly) {
      const {checkHover} = require('./hover.cjs');
      await checkHover(document, observations, save, within);
      save({passed: true, stage: 'complete'});
      return;
    }
    const marker = '# actual VS Code Remote-SSH edit probe';
    if (process.env.UNKERNEL_LAB_VSCODE_RECONNECT) {
      assert.ok(document.getText().includes(marker));
      observations.reconnect = true;
    } else {
      const edit = new vscode.WorkspaceEdit();
      edit.insert(source, new vscode.Position(document.lineCount, 0), '\n' + marker + '\n');
      assert.equal(await within(vscode.workspace.applyEdit(edit), 'Apply remote edit'), true);
      assert.equal(await within(document.save(), 'Save remote edit'), true);
    }
    const saved = Buffer.from(await within(vscode.workspace.fs.readFile(source), 'Read saved source')).toString();
    assert.ok(saved.includes(marker));
    observations.edit = true;
    save({stage: 'remote-edit-saved'});
    // The full acceptance check also requires the four-service Compose stack.
    // Set UNKERNEL_LAB_VSCODE_COMPOSE=1 for that run; the lighter default still
    // proves that the integrated terminal executes a real guest command.
    const requireCompose = course || process.env.UNKERNEL_LAB_VSCODE_COMPOSE === '1';
    await checkTerminal(root, expectedArch, requireCompose, observations, save, within);
    if (course) {
      const {checkCourse} = require('./course.cjs');
      await checkCourse(root, document, observations, save, within);
    }
    save({passed: true, stage: 'complete'});
  } catch (error) {
    save({passed: false, stage: 'failed', failedStage: stage, error: String(error.stack || error)});
    throw error;
  } finally {
    if (process.env.UNKERNEL_LAB_VSCODE_CLOSE === '1') {
      await vscode.commands.executeCommand('workbench.action.closeWindow');
    }
  }
};
