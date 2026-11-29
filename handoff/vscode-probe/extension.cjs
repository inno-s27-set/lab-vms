exports.activate = () => {
  // Normal-window mode preserves diagnostics if VS Code's test host exits
  // before a slow remote extension host finishes its startup handshake.
  if (process.env.UNKERNEL_LAB_VSCODE_AUTORUN === '1') {
    void require('./tests.cjs').run().catch(error => console.error(error));
  }
};
