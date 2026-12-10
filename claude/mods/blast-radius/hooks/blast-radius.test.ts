import { expect, test } from 'claude-code/testing'

const PANE = {
  plugin: 'blast-radius',
  component: 'Pane',
  requestId: 'blast-radius',
  props: { title: 'Blast Radius', isFocused: true, bodyColumns: 80, placement: 'dock', scroll: { offset: 0, bodyRows: 20 }, view: {} },
} as const

// Each hook here stands for the engine beneath the mod: the Bash tool, the session
// folder, a placed pane, and the measuring processes (rm's script reports 2 files).
function engine(on: Parameters<Parameters<typeof test>[1]>[1], ran: string[], faults = { sleep: false }) {
  on('tool.call', (_, e) => {
    ran.push(String((e as { command?: unknown }).command))
    return { result: {} }
  })
  on('session.cwd', () => ({ value: '/work' }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('clock.now', () => ({ value: Date.now() }))
  on('process.run', async (_, e) => {
    const argv = (e as { argv: string[] }).argv
    // The mod waits for an answer by polling `sleep`: really wait, so a button press can land.
    if (argv[0] === 'sleep' && faults.sleep) throw new Error('sleep failed')
    if (argv[0] === 'sleep') await new Promise(resolve => setTimeout(resolve, 5))
    const stdout = argv[0] === 'bash' ? '2 2048 1\n./build/a.js\n./build/b.js\n' : ''
    return { value: { exitCode: 0, stdout, stderr: '' } }
  })
}

async function pressOnPane($: Parameters<Parameters<typeof test>[1]>[0], key: string) {
  for (let i = 0; i < 200; i++) {
    const ui = await $.ui.mount({ ...PANE, surface: 'terminal' })
    if (await ui.find({ type: 'Button', key })) {
      await ui.press({ key })
      await ui.unmount()
      return
    }
    await ui.unmount()
  }
  throw new Error(`no ${key} button on the pane`)
}

test('a command that is not risky runs without a hold', async ($, on) => {
  const ran: string[] = []
  engine(on, ran)
  const res = await $.tool.call({ tool: 'Bash', command: 'ls -la' })
  expect(res.deny).toBeUndefined()
  expect(ran).toEqual(['ls -la'])
})

test('rm -rf is held, and Cancel refuses it without running it', async ($, on) => {
  const ran: string[] = []
  engine(on, ran)
  const call = $.tool.call({ tool: 'Bash', command: 'rm -rf build' })
  await pressOnPane($, 'cancel')
  const res = await call
  expect(res.deny).toContain('the user pressed Cancel')
  expect(ran).toEqual([])
})

test('Proceed runs the held command', async ($, on) => {
  const ran: string[] = []
  engine(on, ran)
  const call = $.tool.call({ tool: 'Bash', command: 'git reset --hard' })
  await pressOnPane($, 'proceed')
  const res = await call
  expect(res.deny).toBeUndefined()
  expect(ran).toEqual(['git reset --hard'])
})

test('a failure in the guard refuses the command instead of letting it run', async ($, on) => {
  const ran: string[] = []
  const faults = { sleep: false }
  engine(on, ran, faults)
  // A second risky call waits in a loop outside the hold's try until the first is answered.
  // Make that wait fail: without a .catch the guard would be skipped and rm would run.
  const first = $.tool.call({ tool: 'Bash', command: 'rm -rf build' })
  for (let i = 0; i < 20; i++) await new Promise(resolve => setTimeout(resolve, 5))
  faults.sleep = true
  const second = await $.tool.call({ tool: 'Bash', command: 'rm -rf dist' })
  expect(second.deny).toContain('blast-radius')
  faults.sleep = false
  await pressOnPane($, 'cancel')
  await first
  expect(ran).toEqual([])
})
