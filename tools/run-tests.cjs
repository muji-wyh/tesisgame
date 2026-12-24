const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { runGodot } = require('./run-godot.cjs');

const root = path.resolve(__dirname, '..');
const groups = {
  core: {
    godot: ['sanctum_core_tests'],
    node: ['web-build-receipt', 'web-server', 'web-templates', 'deployment']
  }
};

const allGroups = Object.keys(groups);

function createPlan(names = ['all']) {
  const godot = new Set();
  const node = new Set();
  for (const name of names.flatMap(n => (n === 'all' ? allGroups : [n]))) {
    if (!Object.hasOwn(groups, name)) {
      throw new Error(`Unknown test group: ${name}. Choose all or ${allGroups.join(', ')}.`);
    }
    for (const suite of groups[name].godot || []) godot.add(suite);
    for (const suite of groups[name].node || []) node.add(`tests/${suite}.test.cjs`);
  }
  return {
    godot: [...godot].map(suite => ({ file: `tests/godot/${suite}.gd` })),
    node: [...node]
  };
}

function runTests(plan) {
  for (const [index, suite] of plan.godot.entries()) {
    console.log(`\n[Godot ${index + 1}/${plan.godot.length}] ${suite.file}`);
    const result = runGodot(['--headless', '--path', '.', '--script', `res://${suite.file}`], { timeout: 180000 });
    process.stdout.write(result.stdout || '');
    process.stderr.write(result.stderr || '');
  }
  if (plan.node.length) {
    console.log(`\n[Node] ${plan.node.length} suites:\n${plan.node.join('\n')}`);
    const result = spawnSync(process.execPath, ['--test', ...plan.node], {
      cwd: root,
      stdio: 'inherit',
      windowsHide: true
    });
    if (result.error) throw new Error(`Could not run Node tests: ${result.error.message}`, { cause: result.error });
    if (result.signal) throw new Error(`Node tests stopped by ${result.signal}.`);
    if (result.status !== 0) return result.status || 1;
  }
  console.log(`\nPassed ${plan.godot.length} Godot suites and ${plan.node.length} Node suites.`);
  return 0;
}

module.exports = { groups, allGroups, createPlan };

if (require.main === module) {
  try {
    const args = process.argv.slice(2);
    const names = args.filter(arg => arg !== '--list');
    const plan = createPlan(names.length ? names : ['all']);
    if (args.includes('--list')) {
      for (const suite of plan.godot) console.log(`Godot: ${suite.file}`);
      for (const file of plan.node) console.log(`Node: ${file}`);
    } else {
      process.exitCode = runTests(plan);
    }
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}
