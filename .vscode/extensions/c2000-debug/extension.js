// Tells VS Code how to start the debug adapter for "type": "c2000" in
// launch.json: the project's own tools/c2000-dap. No build step, no packages.
const path = require('path');
const vscode = require('vscode');

exports.activate = (context) => {
    context.subscriptions.push(
        vscode.debug.registerDebugAdapterDescriptorFactory('c2000', {
            createDebugAdapterDescriptor(session) {
                const root = session.workspaceFolder.uri.fsPath;
                return new vscode.DebugAdapterExecutable(path.join(root, 'tools', 'c2000-dap'));
            },
        })
    );
};
