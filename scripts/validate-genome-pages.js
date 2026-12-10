'use strict'

const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')

const root = path.resolve(__dirname, '..')
const driverSource = fs.readFileSync(path.join(root, 'Behringer_BehringerFCB1010UnO2.js'), 'utf8')
const firmware = fs.readFileSync(path.join(root, 'UnO2_Cubase_OBS_Setup.txt'), 'utf8')
const channels = new Map(Array.from(firmware.matchAll(/^CHANNEL (\w+) = (\d+)$/gm), match => [match[1], Number(match[2])]))
const constants = new Map(Array.from(firmware.matchAll(/^VAR \$(\w+) = (\d+)$/gm), match => [match[1], Number(match[2])]))
const scenes = 'ABCDEFGHIJ'
const sceneControlChanges = Array.from(scenes, letter => constants.get('GENOME_CC_SCENE_' + letter))

function makeCubaseMock(source) {
	const variables = new Map()
	const buttons = []
	const lamps = []
	const pages = []
	const values = []
	const transport = {
		mRecord: 'Record',
		mStart: 'Start',
		mStop: 'Stop',
		mCycleActive: 'Cycle',
		mMetronomeActive: 'Metronome',
		mRewind: 'Rewind',
		mForward: 'Forward'
	}

	function chain(binding) {
		for (const name of ['setTypeDefault', 'setValueTakeOverModeScaled', 'setTypeToggle', 'filterByValueRange']) {
			binding[name] = function () { return this }
		}
		binding.filterByValue = function (value) { this.filter = value; return this }
		return binding
	}

	let activePage
	let time = 0
	const state = new Map()
	const device = {
		getState: key => state.get(key),
		setState: (key, value) => state.set(key, value)
	}

	function select(page) {
		if (activePage && activePage.mOnDeactivate) activePage.mOnDeactivate(device, {})
		activePage = page
		if (page.mOnActivate) page.mOnActivate(device, {})
	}

	function makeValue() {
		const value = {
			current: 0,
			setProcessValue(activeDevice, current) {
				if (this.current === current) return
				this.current = current
				if (this.mOnProcessValueChange) this.mOnProcessValueChange(activeDevice, current)
				const actions = activePage ? activePage.actions.slice() : []
				for (const binding of actions) {
					if (binding.value === this && binding.filter === current) select(binding.target)
				}
			}
		}
		value.mMidiBinding = {
			consuming: true,
			setInputPort() { return this },
			setTypeAbsolute() { return this },
			setIsConsuming(consuming) { this.consuming = consuming; return this },
			bindToNote(channel, number) { Object.assign(this, { type: 'note', channel, number }); return this },
			bindToControlChange(channel, number) { Object.assign(this, { type: 'cc', channel, number }); return this }
		}
		values.push(value)
		return value
	}

	function makeElement() {
		return { mSurfaceValue: makeValue(), setShapeCircle() { return this }, setTypeHorizontal() { return this } }
	}

	const surface = {
		makeBlindPanel() {},
		makeButton(...geometry) { const button = makeElement(); buttons.push({ button, geometry }); return button },
		makeLamp() { const lamp = makeElement(); lamps.push(lamp); return lamp },
		makeFader: makeElement,
		makeLabelField(...geometry) { return { geometry, relateTo(button) { this.button = button } } },
		makeCustomValueVariable(name) { const value = makeValue(); variables.set(name, value); return value }
	}

	function makePage(name) {
		const labels = new Map()
		const actions = []
		const hostBindings = []
		const page = {
			name, labels, actions, hostBindings,
			mHostAccess: {
				mTransport: { mValue: transport },
				mMixConsole: { makeMixerBankZone: () => ({ includeOutputChannels: () => ({ makeMixerBankChannel: () => ({ mValue: { mVolume: 'Volume' } }) }) }) }
			},
			setLabelFieldText(label, text) { labels.set(label, text); return this },
			makeValueBinding(value, target) { const binding = chain({ value, target }); hostBindings.push(binding); return binding },
			makeCommandBinding(value, category, command) { const binding = chain({ value, target: category + '/' + command }); hostBindings.push(binding); return binding },
			makeActionBinding(value, target) { const binding = chain({ value, target }); actions.push(binding); return binding }
		}
		page.mAction = { mActivate: page }
		pages.push(page)
		return page
	}

	const portPair = { expectInputNameEquals() { return this }, expectOutputNameEquals() { return this } }
	const driver = {
		mPorts: { makeMidiInput: () => ({}), makeMidiOutput: () => ({}) },
		mMapping: { makePage },
		mSurface: surface,
		makeDetectionUnit: () => ({ detectPortPair: () => portPair })
	}
	vm.runInNewContext(source, {
		require: name => {
			assert.equal(name, 'midiremote_api_v1')
			return { makeDeviceDriver: () => driver }
		},
		Date: { now: () => time }
	})
	select(pages[0])
	return {
		buttons, lamps, pages, variables, transport,
		selected: () => activePage.name,
		advance: elapsed => { time += elapsed; if (activePage.mOnIdle) activePage.mOnIdle(device, {}) },
		sendCC(actualChannel, number, value) {
			for (const surfaceValue of values) {
				const midi = surfaceValue.mMidiBinding
				if (midi.type === 'cc' && midi.channel === actualChannel - 1 && midi.number === number) {
					surfaceValue.setProcessValue(device, value / 127)
				}
			}
		}
	}
}

function bankInstructions(bank) {
	const opener = 'INIT_BANK bank ' + bank + ' ='
	const start = firmware.indexOf(opener)
	assert.notEqual(start, -1)
	const end = firmware.indexOf('\n}', start)
	assert.notEqual(end, -1)
	return firmware.slice(start, end)
}

function pageEvents(bank) {
	return Array.from(bankInstructions(bank).matchAll(/SendMidi CUBASE_PAGE_CHANNEL CtrlChange \$(\w+) \$(\w+)/g),
		match => [channels.get('CUBASE_PAGE_CHANNEL'), constants.get(match[1]), constants.get(match[2])])
}

assert.deepEqual(sceneControlChanges, [20, 21, 22, 23, 24, 25, 26, 27, 28, 29])
assert.equal(channels.get('GENOME_MIDI_CHANNEL'), 12)
assert.equal(channels.get('CUBASE_PAGE_CHANNEL'), 13)
assert.equal(constants.get('GENOME_ON'), 127)
assert.match(bankInstructions(1), /Pedal 1 = master_volume/)
assert.match(bankInstructions(2), /Pedal 1 = nothing/)
assert.match(bankInstructions(2), /NoteOff \$NOTE_FS1_RECORD[\s\S]+NoteOff \$NOTE_FS2_PLAY[\s\S]+CtrlChange \$PAGE_GENOME_CC \$PAGE_ON/)
assert.doesNotMatch(bankInstructions(1) + bankInstructions(2), /SendMidi GENOME_MIDI_CHANNEL/)
assert.match(firmware, /INIT_FCB =[\s\S]*?GotoBank bank 1/)
assert.doesNotMatch(firmware, /USE_DIRECT_BANKS|NO_UPDOWN_SWITCHES/)
assert.deepEqual(pageEvents(1), [[13, 81, 0], [13, 80, 127]])
assert.deepEqual(pageEvents(2), [[13, 80, 0], [13, 81, 127]])
for (const letter of scenes) {
	assert.match(firmware, new RegExp('TRIGGER_CLICK GENOME_' + letter +
		' = \\{\\n\\s+SendMidi GENOME_MIDI_CHANNEL CtrlChange \\$GENOME_CC_SCENE_' + letter + ' \\$GENOME_ON\\n\\}'))
}

for (const layout of ['wide', 'compact']) {
	const mock = makeCubaseMock(driverSource.replace(/var LAYOUT = '[^']+'/, "var LAYOUT = '" + layout + "'"))
	const [recording, genome] = mock.pages
	assert.equal(mock.buttons.length, 10)
	assert.equal(mock.lamps.length, 10)
	assert.equal(mock.selected(), 'Recording')
	assert.equal(genome.hostBindings.length, 0)
	assert.ok(recording.hostBindings.some(binding => binding.target === mock.transport.mRecord))
	assert.ok(recording.hostBindings.some(binding => binding.target === 'Volume'))
	assert.equal(recording.labels.size, genome.labels.size)
	assert.deepEqual([...recording.labels.keys()], [...genome.labels.keys()])
	assert.ok([...recording.labels.values()].includes('TAP'))
	assert.ok(![...genome.labels.values()].includes('TAP'))
	assert.deepEqual([...recording.labels.values()].filter(label => label.startsWith('FS')),
		['FS1 Rec', 'FS2 Play', 'FS3 Stop', 'FS4 Cycle', 'FS5 Tap', 'FS6 RW', 'FS7 FF', 'FS8 Undo', 'FS9 Click', 'FS10 Res2'])
	assert.deepEqual([...genome.labels.values()].filter(label => label.startsWith('FS')),
		Array.from(scenes, (letter, index) => 'FS' + (index + 1) + ' Scene ' + letter))
	assert.ok(mock.buttons[0].geometry[1] > mock.buttons[5].geometry[1])

	mock.sendCC(12, 81, 127)
	mock.sendCC(13, 81, 0)
	mock.sendCC(12, 20, 127)
	assert.equal(mock.selected(), 'Recording')
	assert.equal(mock.lamps[0].mSurfaceValue.current, 0)
	for (const event of pageEvents(2)) mock.sendCC(...event)
	assert.equal(mock.selected(), 'Genome')
	for (const [index, letter] of [...scenes].entries()) {
		const sceneValue = mock.variables.get('GenomeScene' + letter)
		const midi = sceneValue.mMidiBinding
		assert.equal(midi.channel, 11)
		assert.equal(midi.number, sceneControlChanges[index])
		assert.equal(midi.consuming, false)
		mock.sendCC(10, midi.number, 127)
		assert.equal(mock.lamps[index].mSurfaceValue.current, 0)
		mock.sendCC(12, midi.number, 127)
		assert.equal(mock.lamps[index].mSurfaceValue.current, 1)
		mock.advance(200)
		assert.equal(mock.lamps[index].mSurfaceValue.current, 0)
		mock.sendCC(12, midi.number, 127)
		assert.equal(mock.lamps[index].mSurfaceValue.current, 1, 'same CC works again with no release event')
		mock.advance(200)
	}
	for (const event of pageEvents(1)) mock.sendCC(...event)
	assert.equal(mock.selected(), 'Recording')
	for (const event of pageEvents(2)) mock.sendCC(...event)
	assert.equal(mock.selected(), 'Genome')
}

console.log('MIDI pages and firmware contract verified for wide and compact layouts (mock host).')

