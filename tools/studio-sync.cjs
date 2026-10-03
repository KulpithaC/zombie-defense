// Generate an explicit one-shot MCP import from the same project used by Rojo.
// Run the generated Luau with Studio execute_luau in Edit mode after a backup.
const fs = require('node:fs');
const path = require('node:path');
const workspace = path.resolve(__dirname, '..');
const projectPath = path.resolve(process.argv[2] || path.join(workspace, 'default.project.json'));
const project = JSON.parse(fs.readFileSync(projectPath, 'utf8'));
const entries = [];

function luauString(text) {
  let equals = '';
  while (text.includes(`]${equals}]`)) equals += '=';
  // The leading newline is discarded by Luau's long string parser.
  return `[${equals}[\n${text}]${equals}]`;
}
function sourceEntry(filePath, target) {
  const name = path.basename(filePath);
  if (!name.endsWith('.luau')) throw new Error(`Unsupported source: ${filePath}`);
  const className = name.endsWith('.server.luau') ? 'Script'
    : name.endsWith('.client.luau') ? 'LocalScript' : 'ModuleScript';
  entries.push({ target, className, source: fs.readFileSync(filePath, 'utf8') });
}
function visit(node, target) {
  if (node.$path) {
    const sourcePath = path.resolve(path.dirname(projectPath), node.$path);
    const relative = path.relative(workspace, sourcePath);
    if (relative.startsWith('..') || path.isAbsolute(relative)) throw new Error('Source outside workspace');
    if (fs.statSync(sourcePath).isDirectory()) {
      entries.push({ target, className: 'Folder' });
      for (const file of fs.readdirSync(sourcePath).sort()) {
        const filePath = path.join(sourcePath, file);
        if (fs.statSync(filePath).isDirectory()) throw new Error('Nested directories need an explicit mapping');
        const instanceName = file.replace(/\.(server|client)\.luau$/, '').replace(/\.luau$/, '');
        sourceEntry(filePath, [...target, instanceName]);
      }
    } else sourceEntry(sourcePath, target);
  }
  for (const [key, value] of Object.entries(node)) {
    if (!key.startsWith('$')) visit(value, [...target, key]);
  }
}
visit(project.tree, []);
const rows = entries.map(({ target, className, source }) => {
  const fields = [`path = {${target.map(luauString).join(', ')}}`, `className = ${luauString(className)}`];
  if (source !== undefined) fields.push(`source = ${luauString(source)}`);
  return `{${fields.join(', ')}}`;
});
const code = `-- Generated from ${path.basename(projectPath)}; edit workspace source, then regenerate.
assert(not game:GetService("RunService"):IsRunning(), "Sync requires Edit mode")
local entries = {
${rows.join(',\n')}
}
-- Preflight all paths before changing any source. Never replace class conflicts.
for _, entry in entries do
  local parent = game
  for index, name in entry.path do
    local children = {}
    for _, child in parent:GetChildren() do
      if child.Name == name then table.insert(children, child) end
    end
    assert(#children <= 1, "Duplicate target name: " .. name)
    local child = children[1]
    if not child then break end
    if index == #entry.path then
      assert(child.ClassName == entry.className, "Class conflict: " .. child:GetFullName())
    end
    parent = child
  end
end
local editors = game:GetService("ScriptEditorService")
for _, entry in entries do
  local parent = game
  for index, name in entry.path do
    local child = parent:FindFirstChild(name)
    if not child then
      assert(index > 1, "Missing service: " .. name)
      child = Instance.new(index == #entry.path and entry.className or "Folder")
      child.Name = name
      child.Parent = parent
    end
    parent = child
  end
  if entry.source then
    editors:UpdateSourceAsync(parent, function() return entry.source end)
    assert(parent.Source == entry.source, "Source verification failed: " .. parent:GetFullName())
  end
end
game:GetService("ChangeHistoryService"):SetWaypoint("ZombieMergeDefense Phase 0 source sync")
return "Synced and verified " .. #entries .. " owned instances; map preserved"
`;
const outputDirectory = path.join(workspace, 'build');
fs.mkdirSync(outputDirectory, { recursive: true });
const outputPath = path.join(outputDirectory, projectPath.endsWith('tests.project.json') ? 'studio-sync-tests.luau' : 'studio-sync.luau');
fs.writeFileSync(outputPath, code);
console.log(`Generated ${path.relative(workspace, outputPath)} (${entries.length} instances)`);
