const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {execFile} = require('node:child_process');
const vscode = require('vscode');
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

const project = '/home/student/lab';
const reportPath = path.join(project, '.python-probe-report.json');
const triggerPath = path.join(project, '.run-python-probe');
const venvPython = path.join(project, '.venv', 'bin', 'python');

exports.run = async () => {
  if (vscode.workspace.workspaceFolders?.[0]?.uri.fsPath !== project) return;
  const observations = {stages: []};
  const started = Date.now();
  const mark = (stage, extra = {}) => {
    observations.stages.push({stage, seconds: (Date.now() - started) / 1000, ...extra});
    try {fs.writeFileSync(reportPath + '.tmp', JSON.stringify({
      startedAt: new Date(started).toISOString(), seconds: (Date.now() - started) / 1000,
      ...observations}, null, 2)); fs.renameSync(reportPath + '.tmp', reportPath);
    } catch (error) {console.error(String(error));}
  };
  const within = (label, milliseconds, operation) => {
    let timer;
    return Promise.race([
      operation,
      new Promise((_, reject) => {
        timer = setTimeout(() => reject(new Error(`${label} timed out after ${milliseconds}ms`)), milliseconds);
      }),
    ]).finally(() => clearTimeout(timer));
  };
  const waitFor = async (label, milliseconds, test) => {
    const deadline = Date.now() + milliseconds;
    for (;;) {
      try {const value = await test(); if (value) return value; } catch {}
      if (Date.now() >= deadline) throw new Error(`${label} not ready after ${milliseconds}ms`);
      await delay(2000);
    }
  };
  try {
    // Only run when the maintainer has created the trigger file; a normal
    // student window must never execute this probe.
    if (!fs.existsSync(triggerPath)) return;
    mark('activated');
    for (const id of ['ms-python.python', 'ms-python.vscode-pylance']) {
      if (!vscode.extensions.getExtension(id)) {
        mark('marketplace-install-started', {extension: id});
        await within(`Marketplace install ${id}`, 600_000,
          vscode.commands.executeCommand('workbench.extensions.installExtension', id,
            {enable: true, installPreReleaseVersion: false, donotSync: true}));
        mark('marketplace-install-completed', {extension: id});
      }
    }
    await waitFor('Python and Pylance extensions', 600_000,
      () => vscode.extensions.getExtension('ms-python.python')
        && vscode.extensions.getExtension('ms-python.vscode-pylance'));
    observations.pythonVersion = vscode.extensions.getExtension('ms-python.python').packageJSON.version;
    observations.pylanceVersion = vscode.extensions.getExtension('ms-python.vscode-pylance').packageJSON.version;
    mark('extensions-present', {python: observations.pythonVersion, pylance: observations.pylanceVersion});

    const api = await within('Activate Python extension', 120_000,
      vscode.extensions.getExtension('ms-python.python').activate());
    const environments = api?.environments;
    const active = environments?.getActiveEnvironmentPath
      ? await within('Resolve active interpreter', 60_000, environments.getActiveEnvironmentPath())
      : undefined;
    observations.interpreterPath = active?.path ?? null;
    assert.ok(observations.interpreterPath, 'Python API did not report an active interpreter');
    assert.equal(observations.interpreterPath, venvPython);
    mark('interpreter-selected', {interpreterPath: observations.interpreterPath});

    const importOutput = await new Promise((resolve, reject) => {
      execFile(venvPython, ['-c', 'import fastapi, httpx, pydantic_core, psycopg; print("imports-ok")'],
        {cwd: project, timeout: 120_000}, (error, stdout, stderr) => error
          ? reject(new Error(String(error) + '\n' + stderr)) : resolve(stdout.trim()));
    });
    observations.imports = importOutput;
    assert.equal(importOutput, 'imports-ok');
    mark('venv-imports-ok');

    const source = vscode.Uri.file(path.join(project, 'app', 'main.py'));
    const document = await within('Open main.py', 60_000, vscode.workspace.openTextDocument(source));
    assert.equal(document.languageId, 'python');
    const text = document.getText();
    const definitionIndex = text.indexOf('psycopg.AsyncConnection');
    assert.ok(definitionIndex >= 0, 'Definition target absent from source');
    const definitionPosition = document.positionAt(definitionIndex + 'psycopg.'.length + 1);
    observations.definition = await waitFor('Definition result', 240_000, async () => {
      const result = await within('Definition request', 30_000,
        vscode.commands.executeCommand('vscode.executeDefinitionProvider', source, definitionPosition));
      return result?.length ? result : null;
    });
    observations.definitionTargets = observations.definition.map(location =>
      (location.targetUri || location.uri).fsPath);
    assert.ok(observations.definitionTargets.some(target =>
      target.includes('/.venv/') && target.includes('psycopg')),
      `Definition targets did not point at psycopg in .venv: ${JSON.stringify(observations.definitionTargets)}`);
    mark('definition-ok', {targets: observations.definitionTargets});

    const completionIndex = text.indexOf('httpx.AsyncClient');
    assert.ok(completionIndex >= 0, 'Completion target absent from source');
    const completionPosition = document.positionAt(completionIndex + 'httpx.'.length);
    const completions = await waitFor('Completion result', 240_000, async () => {
      const result = await within('Completion request', 30_000,
        vscode.commands.executeCommand('vscode.executeCompletionItemProvider', source, completionPosition));
      const items = result?.items ?? [];
      return items.some(item => (typeof item.label === 'string' ? item.label : item.label?.label)
        === 'AsyncClient') ? items : null;
    });
    observations.completionCount = completions.length;
    mark('completion-ok', {completionCount: observations.completionCount});

    observations.passed = true;
    fs.unlinkSync(triggerPath);
    mark('complete');
  } catch (error) {
    observations.passed = false;
    observations.error = String(error.stack || error);
    mark('failed');
    throw error;
  }
};
