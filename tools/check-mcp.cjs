// Read-only MCP handshake and Studio discovery. Uses only Node's built-in modules.
const { spawn } = require('node:child_process');
const { createInterface } = require('node:readline');
const { join } = require('node:path');
const { existsSync } = require('node:fs');

const launcher = join(process.env.LOCALAPPDATA, 'Roblox', 'mcp.bat');
if (!existsSync(launcher)) {
  console.error('Enable Studio as MCP server in Roblox Studio first.');
  process.exit(1);
}
const child = spawn('cmd.exe', ['/d', '/c', launcher], {
  windowsHide: true,
  stdio: ['pipe', 'pipe', 'pipe'],
});
const pending = new Map();
let nextId = 0;
let diagnostic = '';
child.stderr.on('data', chunk => { diagnostic = (diagnostic + chunk).slice(-2000); });
const lines = createInterface({ input: child.stdout });
lines.on('line', line => {
  let message;
  try { message = JSON.parse(line); } catch { return; }
  const task = pending.get(message.id);
  if (!task) return;
  pending.delete(message.id);
  clearTimeout(task.timer);
  if (message.error) task.reject(new Error(JSON.stringify(message.error)));
  else task.resolve(message.result);
});
function request(method, params) {
  const id = ++nextId;
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      pending.delete(id);
      reject(new Error(`Timed out: ${method}. Open a place and enable Studio MCP. ${diagnostic}`));
    }, 12000);
    pending.set(id, { resolve, reject, timer });
    child.stdin.write(JSON.stringify({ jsonrpc: '2.0', id, method, params }) + '\n');
  });
}
child.on('error', error => {
  for (const task of pending.values()) {
    clearTimeout(task.timer);
    task.reject(error);
  }
  pending.clear();
});
(async () => {
  try {
    const initialized = await request('initialize', {
      protocolVersion: '2024-11-05', capabilities: {},
      clientInfo: { name: 'roblox-workspace-check', version: '1.0.0' },
    });
    console.log('MCP initialized:', JSON.stringify(initialized.serverInfo));
    child.stdin.write(JSON.stringify({ jsonrpc: '2.0', method: 'notifications/initialized' }) + '\n');
    const catalog = await request('tools/list', {});
    const names = (catalog.tools || []).map(tool => tool.name);
    console.log('Tools:', names.join(', '));
    if (names.length === 0) {
      console.error('MCP responds but exposes no tools. Sign in, open a place, and enable Studio as MCP server in Assistant settings.');
      process.exitCode = 2;
      return;
    }
    if (names.includes('list_roblox_studios')) {
      const studios = await request('tools/call', { name: 'list_roblox_studios', arguments: {} });
      console.log('Studio discovery:', JSON.stringify(studios));
    } else {
      console.log('Server responds, but this version has no list_roblox_studios tool. Live Studio access is not verified.');
    }
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  } finally {
    lines.close();
    child.stdin.end();
    child.kill();
  }
})();
