// Run against the local release build with a visible Chrome window.
// Requires Playwright. No user profile, external site or desktop capture.
const { chromium } = require('playwright');
const { strict: assert } = require('node:assert');
const fs = require('node:fs');

async function main() {
  const port = Number(process.argv[2] || 63498);
  const browser = await chromium.launch({
    channel: 'chrome',
    headless: false,
    args: ['--window-size=1420,1040'],
  });
  try {
    const page = await browser.newPage({ viewport: { width: 1380, height: 900 } });
    await page.goto('http://127.0.0.1:' + port + '/?page=workspace');
    await page.locator('flt-semantics-placeholder').first().evaluate(el => el.click());
    const tab = page.getByRole('button', { name: '万级树', exact: true });
    const b = await tab.boundingBox({ timeout: 15000 });
    await page.mouse.click(b.x + b.width / 2, b.y + b.height / 2);
    await page.getByRole('button', { name: '文件 1–1', exact: true }).waitFor({state:'attached'});
    await page.waitForTimeout(900);
    await page.mouse.move(220, 442);
    const first = async () => {
      const state = await page.locator('body').ariaSnapshot();
      const row = state.match(/button "文件 (\d+)–(\d+)"/);
      assert.ok(row, 'Expected an accessible row from the large tree');
      return (Number(row[1]) - 1) * 100 + Number(row[2]);
    };
    const scroll = (count, name) => page.evaluate(({count, name}) => new Promise(resolve => {
      let hidden = false;
      function frame() {
        if (document.visibilityState !== 'visible') hidden = true;
        if (count-- <= 0) {
          performance.mark(name + '-end');
          resolve(hidden);
          return;
        }
        // Cached DOM nodes are recycled as the lazy tree scrolls.
        document.elementFromPoint(220, 442).dispatchEvent(new WheelEvent('wheel', {
          deltaY: 38, clientX: 220, clientY: 442, bubbles: true, cancelable: true, composed: true,
        }));
        requestAnimationFrame(frame);
      }
      performance.mark(name + '-start');
      requestAnimationFrame(frame);
    }), {count, name});

    const cdp = await browser.newBrowserCDPSession();
    const report = {
      browser: browser.version(), platform: process.platform,
      mode: 'Headed Chrome, local CanvasKit, accessibility on, 1380x900',
      event: 'Display::FrameDisplayed',
      source: 'Chrome Viz display feedback during 300 wheel steps, microseconds',
      runs: [],
    };
    await scroll(65, 'warm');
    await page.waitForTimeout(170);
    for (let i = 1; i <= 3; i++) {
      const label = 'wb-tree-' + i;
      const events = [];
      const onData = ({value}) => {
        for (const e of value) {
          if (e.name === report.event || e.name === 'DrawFrame' || e.name.startsWith(label)) events.push(e);
        }
      };
      cdp.on('Tracing.dataCollected', onData);
      const complete = new Promise(resolve => cdp.once('Tracing.tracingComplete', resolve));
      const before = await first();
      await cdp.send('Tracing.start', {
        categories: 'disabled-by-default-display.framedisplayed,blink.user_timing,disabled-by-default-devtools.timeline.frame',
        transferMode: 'ReportEvents',
      });
      const hidden = await scroll(300, label);
      await page.waitForTimeout(180);
      await cdp.send('Tracing.end');
      const result = await complete;
      cdp.off('Tracing.dataCollected', onData);
      assert.ok(!hidden && !result.dataLossOccurred, 'Hidden tab or lost trace records');
      const after = await first();
      assert.ok(after - before >= 280, 'Tree did not scroll through the expected rows');
      const start = events.find(e => e.name === label + '-start');
      const end = events.find(e => e.name === label + '-end');
      assert.ok(start && end && start.pid === end.pid && end.ts > start.ts);
      const window = events.filter(e => e.ts >= start.ts && e.ts < end.ts);
      const draws = window.filter(e => e.name === 'DrawFrame' && e.pid === start.pid).length;
      const displayed = window.filter(e => e.name === report.event && e.ph === 'I');
      assert.equal(new Set(displayed.map(e => e.pid + '/' + e.tid)).size, 1, 'Ambiguous display timeline');
      // Several submissions can share a single display feedback timestamp.
      // Report that count separately, never as zero-duration refreshes.
      const times = [...new Set(displayed.map(e => e.ts))].sort((a,b) => a-b);
      const coincidentFeedback = displayed.length - times.length;
      assert.ok(times.length >= 151 && draws >= 151 && Math.abs(draws - displayed.length) <= 10,
        'Insufficient or unrelated display events (' + draws + ' draws, ' + times.length + ' displayed)');
      const intervals = times.slice(1).map((t, j) => t - times[j]);
      assert.ok(intervals.every(n => n > 0));
      const sorted = [...intervals].sort((a,b) => a-b);
      const p95 = sorted[Math.ceil(0.95 * sorted.length) - 1];
      const max = sorted.at(-1);
      report.runs.push({before, after, draws, coincidentFeedback, p95, max, intervals});
      console.log('round',i,'rows',before,after,'n',intervals.length,'p95/max ms',p95/1000,max/1000);
    }
    fs.mkdirSync('.dart_tool', {recursive:true});
    fs.writeFileSync('.dart_tool/chrome-present.json', JSON.stringify(report,null,2) + '\n');
    assert.ok(report.runs.every(run => run.p95 <= 20000),'P01 display target exceeded');
  } finally {
    await browser.close();
  }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
