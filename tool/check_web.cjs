// Optional release smoke test. Start a static server for example/build/web
// and run from the package root with Playwright and Chrome installed.
const { chromium } = require('playwright');
const fs = require('node:fs');
const assert = require('node:assert/strict');

async function main() {
  const port = Number(process.argv[2] || 63498);
  const channel = process.argv[3] || 'chrome';
  assert.ok(['chrome', 'msedge'].includes(channel));
  const browser = await chromium.launch({
    channel,
    headless: true,
    args: ['--enable-unsafe-swiftshader'],
  });
  try {
    const page = await browser.newPage({ viewport: { width: 1380, height: 900 } });
    const errors = [];
    page.on('pageerror', e => errors.push(e.message));
    const snapshot = () => page.locator('body').ariaSnapshot();
    const wait = ms => page.waitForTimeout(ms);
    const button = name => page.getByRole('button', { name, exact: true });
    async function open(section) {
      await page.goto('http://127.0.0.1:' + port + '/?page=' + section);
      await page.locator('flt-semantics-placeholder').first().evaluate(e => e.click());
      await button('组件预览').waitFor({ state: 'attached' });
      await wait(500);
    }
    async function check(text) {
      for (let i = 0; i < 40; i++) {
        if ((await snapshot()).includes(text)) return;
        await wait(100);
      }
      throw Error('Missing ' + text + '\n' + (await snapshot()).slice(-750));
    }
    async function center(name, role = 'button') {
      const item = page.getByRole(role, { name, exact: true });
      const b = await item.boundingBox({ timeout: 5000 });
      assert.ok(b, 'Not visible: ' + name);
      return [b.x + b.width / 2, b.y + b.height / 2];
    }
    async function click(name, { role = 'button', mouse = 'left' } = {}) {
      await page.mouse.click(...await center(name, role), { button: mouse });
      await wait(340);
    }
    async function key(name) {
      await page.keyboard.press(name);
      await wait(200);
    }

    // Exercise the ordinary Flutter canvas before activating Web semantics.
    // The Chromium input-method protocol supplies synthetic composition, not
    // a physical keyboard or an OS candidate window.
    await page.addInitScript(() => {
      window.addEventListener('flutter-first-frame', () => { window.firstFrameReady = true; }, { once: true });
    });
    await page.goto('http://127.0.0.1:' + port + '/?page=workspace');
    await page.waitForFunction(() => window.firstFrameReady === true);
    // The example loads its first branch asynchronously after the first frame.
    await wait(750);
    const session = await page.context().newCDPSession(page);
    await page.mouse.click(228, 392);
    await wait(360);
    await key('Tab');
    for (let i = 0; i < 10; i++) {
      await key('Enter');
      // Do not send composition to the canvas while the native editor is
      // still mounting. Verify focus independently on each open.
      await page.waitForFunction(() => {
        let node = document.activeElement;
        while (node?.shadowRoot?.activeElement) node = node.shadowRoot.activeElement;
        return node?.matches('input, textarea') && node.value === '';
      }, null, { timeout: 5000 });
      await session.send('Input.imeSetComposition', {
        text: 'zhangwei', selectionStart: 8, selectionEnd: 8,
      });
      await wait(110);
      assert.ok(await page.evaluate(() => {
        let focus = document.activeElement;
        while (focus?.shadowRoot?.activeElement) focus = focus.shadowRoot.activeElement;
        return focus?.value === 'zhangwei';
      }), 'The composing field lost its text or focus on cycle ' + (i + 1));
      await session.send('Input.insertText', { text: '张伟' });
      await wait(500);
      if (i < 9) await key('Escape');
    }
    await key('ArrowDown');
    await key('Enter');
    await wait(700);
    await page.locator('flt-semantics-placeholder').first().evaluate(e => e.click());
    await check('p-04');
    console.log(channel, '10 composition cycles, cancellation and assignment passed');
    await session.detach();

    // Test the same catalog entry point that ships on Pages, including a
    // real mouse drag. A keyboard-only grid test cannot catch pointer issues.
    await page.goto('http://127.0.0.1:' + port + '/');
    await page.locator('flt-semantics-placeholder').first().evaluate(e => e.click());
    const version = fs.readFileSync('pubspec.yaml', 'utf8').match(/^version: (\S+)/m)[1];
    await check('Workbench Kit v' + version);
    await check('已选 6 个单元格');
    await page.mouse.move(...await center('1 宽度 (px) 1920'));
    await page.mouse.down();
    await page.mouse.move(...await center('2 高度 (px) 1920'), { steps: 8 });
    await page.mouse.up();
    await check('已选 4 个单元格');
    await click('快速开始');
    await check('--git-ref=v' + version);
    await key('Escape');
    for (const [name, api] of Object.entries({
      选择器: 'WbSelect', 表单: 'WbForm', 树形视图: 'WbTree',
      数据表格: 'WbDataGrid', 属性面板: 'WbPropertyGrid',
      文件浏览器: 'WbFileExplorer', 右键菜单: 'WbContextMenu',
      命令面板: 'WbCommandPalette', 分栏: 'WbSplitView', 停靠布局: 'WbDockLayout',
    })) {
      await click(name);
      await check(name + ' ' + api);
      await check('复制代码');
      await click('API 文档');
      await check('package:workbench_kit/workbench_kit.dart');
      await click('交互示例');
      await check('复制代码');
    }
    await key('Control+k');
    await page.keyboard.insertText('WbSelect');
    await key('Enter');
    await check('选择器 WbSelect');
    console.log('Catalog: version, range selection, all 10 examples, API tabs and search passed');
    await open('studio');
    await click('下次操作失败', { role: 'checkbox' });
    await click('Splash.png');
    await key('F2');
    await key('Control+a');
    await page.keyboard.insertText('Banner-new.png');
    await key('Enter');
    await check('操作失败，原文件未改变');
    await key('Enter');
    await check('button "Banner-new.png"');
    await click('尺寸表');
    await click('1 宽度 · px 1920');
    await key('F2');
    // Deliberately avoid clicking the editor or forcing focus.
    await page.keyboard.insertText('2048');
    await key('Enter');
    await check('1 宽度 · px 2048');
    console.log('Studio: keyboard rename, retry and grid commit passed');

    await open('workspace');
    await click('首页封面', { mouse: 'right' });
    await check('更换负责人 Ctrl+E');
    await key('Escape');
    await click('首页封面');
    await key('Control+k');
    await page.keyboard.insertText('更换负责人');
    await check('资源 更换负责人');
    await key('Enter');
    await check('button "设计稿" [expanded]');
    await check('林静 · 产品组, 已选中, 第1项，共9项');
    await check('button "张伟 · 设计组"');
    await page.keyboard.insertText('张伟');
    await wait(550);
    await check('button "张伟 · 已停用" [disabled]');
    await check('张伟 · 研发组, 第1项，共3项');
    // Flip the popup in both directions. Reordering the Web semantics DOM
    // can blur the actual input even when Flutter still holds its FocusNode.
    for (const height of [800, 900]) {
      await page.setViewportSize({ width: 1380, height });
      let positioned = false;
      for (let i = 0; i < 40 && !positioned; i++) {
        positioned = await button('张伟 · 研发组').evaluate((option, above) => {
          let input = document.activeElement;
          while (input?.shadowRoot?.activeElement) input = input.shadowRoot.activeElement;
          if (input?.value !== '张伟') return false;
          const box = input.getBoundingClientRect();
          const row = option.getBoundingClientRect();
          // The semantics hit boxes include a pixel of shared padding.
          // The option's clickable center must land outside the editor.
          const center = row.top + row.height / 2;
          return above ? center < box.top : center > box.bottom;
        }, height === 800, { timeout: 2000 });
        if (!positioned) await wait(100);
      }
      assert.ok(positioned, 'Lost the focused query or popup position at height ' + height);
      await check('张伟 · 研发组, 第1项，共3项');
    }
    await key('ArrowDown');
    await check('张伟 · 设计组, 第2项，共3项');
    await key('ArrowDown');
    await check('张伟 · 设计组, 第2项，共3项');
    await key('Enter');
    await check('p-04');
    await key('Shift+Tab');
    await key('ArrowDown');
    await key('Enter');
    await check('p-02');
    await check('f-splash');
    await key('ArrowUp');
    await key('Enter');
    await check('p-04');
    await check('已保存');
    await click('加载失败');
    await click('设计稿, 加载失败 · 重试');
    await check('button "启动图"');
    console.log('Workspace: menu, commands, assignment and branch retry passed');

    await click('万级树');
    await check('button "文件 1–1"');
    await wait(750);
    await page.mouse.move(220, 442);
    await wait(340);
    const first = async () => (await snapshot()).split('\n')
      .find(line => line.includes('button "文件 '))?.trim();
    // rAF cadence is not a physical presentation timestamp.
    const measure = n => page.evaluate(count => new Promise(resolve => {
      const times = [];
      function tick(t) {
        times.push(t);
        if (times.length > count) {
          resolve(times.slice(1).map((v, i) => +(v - times[i]).toFixed(3)));
          return;
        }
        document.elementFromPoint(220, 442).dispatchEvent(new WheelEvent('wheel', {
          deltaY: 38, clientX: 220, clientY: 442, bubbles: true, cancelable: true, composed: true,
        }));
        requestAnimationFrame(tick);
      }
      requestAnimationFrame(tick);
    }), n);

    await measure(40);
    await wait(170);
    const data = {
      browser: browser.version(),
      mode: 'Headless ' + channel + ', Flutter release CanvasKit, accessibility on, 1380x900',
      source: 'requestAnimationFrame intervals, milliseconds, one synthetic 38px wheel event each frame',
      runs: [],
    };
    for (let i = 1; i <= 3; i++) {
      const before = await first();
      const intervals = await measure(150);
      await wait(130);
      const after = await first();
      assert.ok(before && after && before !== after, 'Tree did not scroll');
      const ordered = [...intervals].sort((a, b) => a - b);
      const p95 = ordered[142], max = ordered.at(-1);
      console.log('rAF', i, before, after, p95, max);
      data.runs.push({ before, after, p95, max, intervals });
    }
    // Cached semantic nodes can lie above the clip. Focus a visible row.
    await page.mouse.click(220, 442);
    await wait(340);
    await key('End');
    await key('Enter');
    await check('f-99-98');
    await key('Home');
    await key('ArrowRight');
    await key('Enter');
    await check('f-0-0');
    assert.deepEqual(errors, []);
    fs.mkdirSync('.dart_tool', { recursive: true });
    fs.writeFileSync('.dart_tool/web-scroll-' + channel + '.json', JSON.stringify(data, null, 2) + '\n');
    console.log('Tree: scroll, End and Home passed in ' + channel + ' ' + browser.version());
  } finally {
    await browser.close();
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
