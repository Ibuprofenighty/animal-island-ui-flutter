# Verification and limitations / 验证与限制

This experimental library has scoped usability evidence, not complete production or all-platform visual acceptance. A build, registered route or passing widget test does not establish every visible state. Original failed measurements remain failures; accepted limitations are not passing tests.

本实验库具有有限范围的可用性证据，尚未完成完整生产或全平台视觉验收。构建、路由登记和组件测试通过不代表全部可见状态通过；已接受的限制不将原始失败改成通过。

## Accepted limits / 已接受限制

- **Select semantics:** the supported SDK projects button/text-field semantics rather than the complete combobox role. Keyboard, focus, names, states and IME remain required. No SDK fork or DOM shim is used.
- **Home and Carousel contrast:** only the named Gallery wallpaper text and photo captions follow the reference-priority exceptions in [DESIGN](DESIGN.md#home-host-and-photo-gradient). They may fall below 4.5:1. Other text, controls and focus retain their existing requirements.
- **Icon scrolling:** actual-load scrolling can have long observation intervals. Simultaneous host activity may contribute, but has not been established as the sole cause. There is no all-content or all-platform 60fps guarantee.

- **Select 语义：**受支持 SDK 使用 button/text-field 投射，未实现完整 combobox 角色；键盘、焦点、名称、状态和输入法要求保持，不使用 SDK 分叉或 DOM 垫片。
- **首页及轮播对比度：**仅[设计契约](DESIGN.md#home-host-and-photo-gradient)明确的首页背景文字和照片说明采用参考优先例外，可能低于 4.5:1；其他文字、控件及焦点不豁免。
- **图标滚动：**实际负载下可能出现较长观测间隔；同时使用电脑可能贡献负载，但未证明是唯一原因，不承诺全内容、全平台 60fps。

## Reference comparison (2.2.1 round) / 参考对比（2.2.1 轮，2026-11-13）

All 42 routes (40 components, Home, Skill) were compared with the reference at 1440×1000 and 375×812 in three review passes; differences were fixed or registered in [DESIGN](DESIGN.md#measured-color-differences). After the last pass no page has an unresolved difference beyond the registered ones and low-impact notes. This is a scoped static review, not platform acceptance:

- Our frames come from the Flutter test host at pixel ratio 1, not the Windows engine or a browser.
- Reference frames come from the live site, then newer than the pinned version (2.2.1); for the 16 components changed upstream since the pin, the pinned source was the authority.
- Stills show resting states. Hover, press, keyboard and motion were compared from source and covered by tests, not observed side by side.
- Component and route statuses stay `NOT_ACCEPTED` until Windows and Web runs and the owner's sign-off exist.

Decided by the owner (2026-11-16): the checked Checkbox/Radio mark keeps the reference white as a registered exception; the flame icon outline keeps following the Tag colour; Modal and Image preview keep one shared dialog entrance; the Tabs active dot follows the pinned 2.2.1 source (it inherits the active label colour). Open decisions: CountUp named easings; Rate star silhouette; whether near-duplicate reference colours should be merged.

42 个路由（40 组件、首页、Skill）在 1440×1000 与 375×812 下与参考经三轮比对，差异已修复或登记于[设计文档](DESIGN.md#measured-color-differences)；末轮后各页仅余已登记差异和低影响备注。此为有限范围的静态审查，不是平台验收：我方画面来自 Flutter 测试宿主（像素比 1），非 Windows 引擎或浏览器；参考画面来自线上站，当时已新于固定的 2.2.1 版本，上游在固定版本后改动的 16 个组件以固定源码为准；静态图只含静止状态，悬停、按压、键盘与动效依据源码比对并由测试覆盖，未并排观察；在取得 Windows、Web 实跑和所有者签收前，组件与路由状态保持 `NOT_ACCEPTED`。所有者已决定（2026-11-16）：选中对勾保持参考白色并登记例外；火焰图标轮廓继续跟随 Tag 颜色；Modal 与图片预览保持共用入场；Tabs 选中圆点以固定 2.2.1 源码为准（继承选中标签颜色）。待决事项：CountUp 具名缓动、Rate 星形轮廓、参考近似重复色是否合并。

## Windows engine run (2.2.1 round) / Windows 引擎实跑（2.2.1 轮，2026-11-13）

All seven `example/integration_test` entries ran on the Windows engine (Debug, one workstation display) and pass: Gallery flow, catalog geometry, motion coverage, icon contexts (capture only, review pending), Select follow-up and the shared component scenarios. Three oracles that sample animation values at exact elapsed times run only under the fake clock of `flutter test` and are skipped on the engine (`test/support/fake_clock_only.dart`): Carousel curves, the sidebar NEW-badge pulse and the Background wallpaper fade. These runs do not establish OS outer-window, physical-display or frame-rate behaviour.

七个 `example/integration_test` 入口已在 Windows 引擎（Debug，单台工作站显示器）上运行并全部通过：Gallery 流程、目录几何、动效覆盖、图标上下文（仅采集，待人工审阅）、Select 后续与共享组件场景。三项按精确经过时间采样动画数值的断言只在 `flutter test` 假时钟下运行，引擎上跳过（`test/support/fake_clock_only.dart`）：Carousel 曲线、侧栏 NEW 徽标脉冲、Background 壁纸淡入。这些运行不证明系统外窗、物理屏幕或帧率表现。

## Browser run (2.2.1 round) / 浏览器实跑（2.2.1 轮，2026-11-16）

The release Web build (CanvasKit, local static server) was opened in one Chromium-based browser. All 42 routes loaded without script errors; the only failed requests are the two deliberately missing images of the Image and Avatar error examples. Observed and compared with the live reference: Button and Select pages at a 1440×1000 emulated viewport (downscaled capture), the Select side popup with its highlighted selection, the description typewriter, and at a real 322px-wide viewport the narrow shell, the game-shaped Modal with focus ring and custom cursor, and Escape closing it. This is a scoped spot check: other pages' interactions, hover intermediate frames, Edge, Firefox, Safari and the 375px capture were not observed.

发布版 Web 构建（CanvasKit，本地静态服务器）在一个 Chromium 内核浏览器中打开：42 个路由全部加载且无脚本错误，仅有 Image 与 Avatar 失败示例故意缺失的两张图片请求失败。已观察并与线上参考对照：1440×1000 模拟视口（缩小采集）下的 Button、Select 页面，Select 侧边弹层及选中高亮，说明文字打字机；实际 322px 宽视口下的窄屏外壳、异形 Modal（焦点环、自定义光标）及 Esc 关闭。此为有限抽查：其余页面的交互、悬停中间帧、Edge、Firefox、Safari 与 375px 采集均未观察。

## Reference 4.0.0 port / 4.0.0 移植（2026-11-17）

The reference is re-pinned from 2.2.1 to 4.0.0 (`docs/reference-gallery.json`; `docs/reference-page-inventory.json` lists 63 routes). All 63 routes now have Gallery stories: `tool/reference_coverage.py` reports no missing route and the status `READY_FOR_VISUAL_REVIEW`, which means a visual review can start and is not acceptance. This round implemented the ports of existing components (Divider, Progress, Upload, Select, Button, Cursor, Modal, DatePicker, TimePicker, Time, Loading, Countdown), the new Calendar, NoData and Chart (19 kinds) and the 709-glyph icon set, and updated Home, the Skill page and the Gallery shell. On the Flutter test host, after the icon rules of 2026-11-17 ([DESIGN](DESIGN.md#owner-decisions-2026-11-17)), `IslandTimeStyle`, the dark Cursor highlight the Drawer/BackTop layering change and the fixes from the page-by-page comparison, the library's 754 tests and the Gallery's 376 tests pass (counts as of 2026-11-19) and analysis is clean. The Web and Windows release builds succeed; the only browser work of this round is the interaction comparison of 2026-11-19 below, so the 2.2.1 sections above do not cover these changes. Independent source reviews were done for the ported components and for Calendar, NoData and Chart, and their findings were fixed. Measured contrast figures and open owner decisions are in [DESIGN](DESIGN.md#pending-owner-decisions-400). All component and route statuses stay `NOT_ACCEPTED`.

On 2026-11-17 a page-by-page comparison against the live reference was made for the 63 inventory routes plus Home, at 1440x1000 and 375x812. The reference screenshots come from the live site, which may serve 4.0.1 rather than the pinned 4.0.0; ours come from the Flutter Windows engine in debug mode at device pixel ratio 1 with reduced motion. Hover, pressed, keyboard and motion states were compared from source only, not captured. The findings were fixed or registered in [DESIGN](DESIGN.md#measured-color-differences). A second capture and review followed those fixes, then a rework and a spot review of the eleven reworked items on a third capture: six were closed, three more (Table header at 375, Calendar toolbar at 375, Progress fill highlight) were then fixed and the Table and Calendar ones confirmed on a fourth capture; the Progress one is pinned by a host test only. The Upload tip and NoData text offsets remain as registered. The comparison does not change any status.

On 2026-11-18 all seven `example/integration_test` entries ran on the Windows engine (Debug, one workstation display, device pixel ratio 1) at the state described above and pass: Gallery flow, Select/Button follow-up (36), shared component scenarios (90, 4 skipped), motion coverage (27), icon contexts (capture only, review pending), catalog geometry (43, 1 skipped) and the 840-frame capture. Two observations from these runs: the hover-position oracle in `test/button_states_test.dart` failed two of three live-clock runs by 0.001-0.002px at its 0.001px tolerance, which is below the resolution of `Cubic.transform`; the tolerance is now 0.005px, with the derivation in the test, and three further runs pass. On 2026-11-17, runs made while a full-screen game occupied the same display stalled, timed out or exited mid-run; they were discarded and repeated, and the cause was not investigated further.

On 2026-11-19 the release Web build and the live reference were driven side by side in one Chromium-based browser for hover, keyboard focus and click behaviour, route by route. Findings that were confirmed against the pinned source were fixed and pinned by host tests: focus indicators now follow `:focus-visible`, the DatePicker month and year views lost their footer and use 一月–十二月, the Chart data table keeps its column widths, Gallery routes no longer share story state and a sidebar press clears a stale keyboard highlight. Differences kept on purpose are registered in [DESIGN](DESIGN.md#behaviour-differences-400). Limits of this comparison: the browser pane was not displayed while it ran, so no transition timing or motion was observed on either site and pressed states were not observed; skeleton, progress, title, divider-comp, background, no-data, time and the chart routes area, mount, mix, ring, rose, scatter, bubble, arcbar and funnel were not covered, and avatar, badge, countdown, countup, loading, footer and typewriter only in part; the fixes themselves were confirmed by tests, not re-observed in the browser. Afterwards `tool/verify.py --builds`, the six assertion entries of `example/integration_test` and the 840-frame capture ran on the Windows engine (Debug, device pixel ratio 1) and pass. Later the same day the built-in copy was moved to `IslandLocalizations` (Chinese and English) and the Drawer body and footer were aligned to the text direction; `tool/verify.py --builds` and the six assertion entries of `example/integration_test` pass on that state on the Windows engine (one entry stalls while the display is off and was run with the display held on), the 840-frame capture of that day predates it. On 2026-11-20 the capture was repeated on that state in Chinese and, with `ISLAND_GALLERY_LOCALE=en`, in English (840 frames each, no layout exception). Against the earlier capture 804 Chinese frames are byte-identical; the other 36 are on home, image, carousel, title, time and countdown, whose content differs from run to run (of these only the home pattern was looked at). The English frames differ from the Chinese ones in 524 files; the size and place of every difference was measured and 12 frames on 9 routes were read by eye (upload, calendar, pagination, chart-column, no-data, codeblock, date-picker, form, table) with no truncated or overflowing text found; the other frames were not read. `example/integration_test/english_copy_test.dart` opens the English DatePicker day, month, year and range panels, the TimePicker panel, the empty Select panel and the default Modal at 1440 and 375 wide, passes, and 8 of its 14 screenshots were read. The Gallery stories themselves stay Chinese, so this checks the library's English copy inside Chinese pages; English was not checked on the Web build. Chart tooltip `builder` widening is checked by host tests only. Statuses are unchanged.

On 2026-11-20 and 2026-11-21 the open items of that round were worked through. The right-to-left Drawer and the Chart tooltip with default, 300px and 900px `builder` content were rendered on the Windows engine and looked at (title at the right, close button at the left, footer at the left; the panel widens with its content up to 400px and flips to the other side). An English Web build was opened in the browser on date-picker (day and year views), time-picker, pagination, calendar and upload with no Chinese library copy or truncated text seen; the other routes were not opened in English. All 63 routes were then compared with the live reference for pressed states and declared motion, and the routes left out on 2026-11-19 for hover, focus and click as well. Limits: the browser pane was again not displayed, so motion was compared as the reference's declared CSS transitions and keyframes (pinned 4.0.0 source and computed styles) against this library's source and host tests, not watched frame by frame; pressed states were forced on the reference DOM; several chart routes were exercised for hover and tooltip only; the viewport was 1024 x 768 and resized during the run. Fixed and pinned by tests: the Rate pop keyframes, the Carousel durations (.35s and .25s) and its keys while a control has focus, four easing curves, the Chart focus ring after Escape and the focus left after a pointer press on the restore action, the Home icon float cycles, and the Progress demo slider halo. Kept differences are registered in [DESIGN](DESIGN.md#behaviour-differences-400). Not settled by this comparison: the default Button hover and pressed ink against the reference, the Input focus border and danger pressed colours (taken to fall under the accessibility colour rule, not re-measured), the Drawer radius easing, and the Progress demo re-enable timing (measured in a throttled hidden page). Three residual offsets were traced and fixed: Gallery text is painted on whole device pixels (the second Upload tip was 1px low), the default NoData title uses the reference baseline and NoData balances its wrapped lines, and the Chart description uses the 20.390625px line (the scrollbar under successive charts at 375 had drifted 1-2px). On the new capture the Upload tips, the NoData title and description and the chart-column scrollbars at 375 lie on the reference pixel rows; the Progress captions already did; glyph edges still differ by up to 1px from text rasterisation. `tool/verify.py --builds`, the six assertion entries of `example/integration_test` and the capture (839 PNG files, no layout exception) pass on this state on the Windows engine with the display held on; apart from the regions named above the new frames were not read. Statuses are unchanged.

On 2026-11-23 the reference pin moved from 4.0.0 to 4.0.1 (`docs/reference-gallery.json`). The upstream difference `v4.0.0...v4.0.1` (4 commits, 26 files) was read in full: it changes no demo page and no component style. Packaging, server-rendering and React-version fixes have no counterpart here. Taken over and pinned by host tests: `IslandSelect.uncontrolled`, the Calendar day cell, Pagination size button and Upload trigger names, and the Notification roles. Four items are registered in [DESIGN](DESIGN.md#behaviour-differences-400) (placeholders before mount, Notification roles outside the Web, Select `className`/`style`, font `unicode-range` subsets). The Web roles are not covered by a test (the browser test harness did not start on this workstation); they were read once in the DOM of the release Web build: an error notification is `role="alert"` and an info notification `role="status"`. No screen reader was run, and the roles of a pressable notification were not read. The page-by-page comparisons above were made against the live site and the 4.0.0 source and were not repeated; the inventory commit was updated by hand because the difference touches no page. `tool/verify.py --builds` passes on this state; the six Windows-engine assertion entries were rerun on this state on 2026-11-23 and pass with the same counts as the previous round (1, 37, 27, 43 with 1 skipped, 2, 90 with 4 skipped), the entry edited for the new Pagination name included. The capture was not rerun. Statuses are unchanged.

On 2026-11-24 the reference pin moved to upstream main, six commits after the v4.0.1 tag and not released (`docs/reference-gallery.json`); the inventory lists 64 routes. Taken over: the Scrollbar component with its page, and the Skill page intro that plays only when entered from the home page. The Scrollbar page is not on the live site, so it was built from the upstream source and styles alone: there is no side-by-side capture, and its layout, the thumb length rule and the minimum thumb length are unobserved. Host tests pin the component and the page; the page was opened once in the release Web build at 1440 wide and its four sections, six areas and thumbs were seen. Hover, drag, wheel containment and keyboard scrolling were not exercised in a browser or on the Windows engine, only in host tests. `tool/verify.py --builds` passes on this state (Web build, Windows build and the Windows Gallery flow); the other five Windows-engine entries and the capture were not rerun. Not taken over: naive-icons 1.17.0 ([DESIGN](DESIGN.md#behaviour-differences-400)). Outside the Web an error notification still cannot interrupt: the SDK documents announcement assertiveness as Web only. Statuses are unchanged.

On 2026-11-25 the upstream demo was built locally from the pinned commit and the Scrollbar page compared side by side with the release Web build at 1440 wide in Chrome 157, driven with the same pointer, wheel and key input. Found and fixed: demo rows were 14px and are 16px on a 25px line (44px rows, a 67px horizontal area), Home and End did nothing on the Web, and the focus ring showed after a pointer press. After the fixes the six areas, the content and scroll extents, the thumb length and its positions at rest, after a wheel step, at the end and after a drag agree to the pixel or within one; the hover colour is the same and the resting colour is the registered difference. Wheel containment holds on both. Registered differences: paging and arrow steps, and the focus ring ([DESIGN](DESIGN.md#behaviour-differences-400)). Not compared: 375 wide, the `both` direction (the reference page has no such demo), dark theme, touch input, and browsers other than Chrome. naive-icons 1.17.0 is imported (936 glyphs); the paint outcomes of the 228 added glyphs are measured only, and 42 roles and the `rope` glyph keep upstream paint by owner decision of 2026-11-25, uncertified ([MAINTENANCE](MAINTENANCE.md)). On this state `tool/verify.py --builds` passes and the six Windows-engine entries were rerun with the display held on and pass (gallery, select_button_followup, motion_coverage, catalog_geometry_native, english_copy, tag_close); the capture was not rerun, and no Windows-engine entry exercises the Scrollbar's hover, drag, wheel or keys, which were driven in Chrome only. Statuses are unchanged.

The 0.4.0 accessibility and performance pass (2026-11-25) changed behaviour the reference does not have; each item is an owner decision ([DESIGN](DESIGN.md#owner-decisions-2026-11-25)) and none is a parity claim. On this state `tool/verify.py --builds` passes and the six Windows-engine entries were rerun with the display held on and pass (gallery, select_button_followup, motion_coverage, catalog_geometry_native, english_copy, tag_close). Not verified: the performance changes were not profiled on a device; the painting changes (Chart layer bounds and repaint rule, dot pattern, sprinkles) were not compared with the reference pixel by pixel and the capture was not rerun; the keyboard, text-scale, reduced-motion and right-to-left changes are covered by widget tests only, not by a screen reader or a manual pass. Statuses are unchanged.

参考已由 2.2.1 重新固定到 4.0.0（`docs/reference-gallery.json`；`docs/reference-page-inventory.json` 含 63 个路由）。63 个路由现均有 Gallery 展示：`tool/reference_coverage.py` 报告无缺失路由，状态为 `READY_FOR_VISUAL_REVIEW`，仅表示可以开始视觉审查，不是验收。本轮实现了既有组件（Divider、Progress、Upload、Select、Button、Cursor、Modal、DatePicker、TimePicker、Time、Loading、Countdown）的移植、新增的 Calendar、NoData 与 Chart（19 种）以及 709 个图标，并更新了首页、Skill 页与 Gallery 外壳。在 Flutter 测试宿主上，2026-11-17 的图标规则（见[设计文档](DESIGN.md#owner-decisions-2026-11-17)）、`IslandTimeStyle`、深色 Cursor 高亮、Drawer/BackTop 层级改动与逐页对照修复之后，库的 754 项测试与 Gallery 的 376 项测试全部通过（2026-11-19 的数字），静态分析无问题。Web 与 Windows 发布构建成功；本轮的浏览器工作仅有下文 2026-11-19 的交互对照，因此上文 2.2.1 轮各节不覆盖这些改动。已对移植组件及 Calendar、NoData、Chart 做独立源码审查，所提问题已修复。实测对比度与待决事项见[设计文档](DESIGN.md#pending-owner-decisions-400)。所有组件与路由状态保持 `NOT_ACCEPTED`。

2026-11-17 对 63 个清单路由及首页，在 1440x1000 与 375x812 两种视口下与线上参考做了逐页对比。参考截图取自线上站点，其版本可能是 4.0.1 而非固定的 4.0.0；本库截图取自 Flutter Windows 引擎，调试模式，设备像素比 1，减少动态。悬停、按下、键盘与动效状态仅按源码对比，未截图。所发现的差异已修复或登记于[设计文档](DESIGN.md#measured-color-differences)。修复后做了第二次采集与审查，随后返工，并在第三次采集上抽查了十一个返工项：六项已关闭，另有三项（375 宽度下的 Table 表头、Calendar 工具栏，以及 Progress 填充高光）随后修复，其中 Table 与 Calendar 已在第四次采集上确认，Progress 仅由宿主测试固定。Upload 提示行与 NoData 文字的偏移仍按登记保留。该对比不改变任何状态。

2026-11-18，七个 `example/integration_test` 入口在上述状态下于 Windows 引擎（Debug，单台工作站显示器，设备像素比 1）运行并全部通过：Gallery 流程、Select/Button 后续（36 项）、共享组件场景（90 项，跳过 4 项）、动效覆盖（27 项）、图标上下文（仅采集，待人工审阅）、目录几何（43 项，跳过 1 项）以及 840 帧采集。运行中的两点观察：`test/button_states_test.dart` 的悬停位置断言在真实时钟下三次运行中有两次以 0.001–0.002px 超出其 0.001px 容差，该容差小于 `Cubic.transform` 的分辨率；现改为 0.005px，推导写在测试中，此后三次运行均通过。2026-11-17 在同一显示器被全屏游戏占用时进行的运行出现停滞、超时或中途退出，这些结果已作废并重跑，原因未进一步调查。

2026-11-19，在一个 Chromium 内核浏览器中把发布版 Web 构建与线上参考并排操作，逐路由对照悬停、键盘焦点与点击行为。经固定源码确认的差异已修复并由宿主测试固定：焦点指示遵循 `:focus-visible`；DatePicker 的月、年视图去掉页脚并使用 一月–十二月；Chart 数据表保持列宽；Gallery 各路由不再共享示例状态，侧边栏按下会清除残留的键盘高亮。有意保留的差异登记于[设计文档](DESIGN.md#behaviour-differences-400)。本次对照的局限：运行期间浏览器面板未显示，两边的过渡时长与动效均未观察到，按下态也未观察；skeleton、progress、title、divider-comp、background、no-data、time 以及图表的 area、mount、mix、ring、rose、scatter、bubble、arcbar、funnel 路由未覆盖，avatar、badge、countdown、countup、loading、footer、typewriter 仅部分覆盖；修复本身由测试确认，未在浏览器中复看。随后 `tool/verify.py --builds`、`example/integration_test` 的六个断言入口与 840 帧采集在 Windows 引擎（Debug，设备像素比 1）上运行并通过。同日稍后，内置文案改由 `IslandLocalizations` 提供（中文、英文），Drawer 的正文与页脚改为跟随文字方向；`tool/verify.py --builds` 与 `example/integration_test` 的六个断言入口在该状态下于 Windows 引擎上通过（其中一个入口在显示器关闭时会停住，运行时保持了显示器开启），当日的 840 帧采集早于此改动。2026-11-20 在该状态下重新采集了中文，并以 `ISLAND_GALLERY_LOCALE=en` 采集了英文（各 840 帧，无布局异常）。与此前采集相比，中文有 804 帧逐字节一致；其余 36 帧位于 home、image、carousel、title、time、countdown，这些页面的内容每次运行都不同（其中只查看了首页图案）。英文与中文有 524 个文件不同；每处差异的大小与位置均已测量，并人工查看了 9 个路由的 12 帧（upload、calendar、pagination、chart-column、no-data、codeblock、date-picker、form、table），未发现文字截断或溢出；其余帧未逐张查看。`example/integration_test/english_copy_test.dart` 在 1440 与 375 宽度下打开英文的 DatePicker 日、月、年与范围面板、TimePicker 面板、空 Select 面板和默认 Modal，测试通过，14 张截图中查看了 8 张。Gallery 示例本身仍为中文，因此核对的是中文页面中的库英文文案；Web 构建未做英文核对。Chart 提示框 `builder` 变宽仅由宿主测试检查。状态不变。

2026-11-20 至 2026-11-21 处理了上一轮遗留的事项。在 Windows 引擎上渲染并查看了从右到左的 Drawer，以及默认、300px、900px `builder` 内容下的 Chart 提示框（标题在右、关闭按钮在左、页脚在左；面板随内容变宽，最宽 400px，并翻到另一侧）。在浏览器中打开英文 Web 构建，查看了 date-picker（日、年视图）、time-picker、pagination、calendar、upload，未见中文库文案或文字截断；其余路由未以英文打开。随后对全部 63 个路由与线上参考对照了按下态与声明的动效，2026-11-19 未覆盖的路由还对照了悬停、焦点与点击。局限：浏览器面板仍未显示，动效是以参考声明的 CSS 过渡与关键帧（固定的 4.0.0 源码与计算样式）对照本库源码和宿主测试，并非逐帧观看；参考侧的按下态是在 DOM 上强制出来的；若干图表路由只操作了悬停与提示框；视口为 1024 x 768，运行中被调整过大小。已修复并由测试固定：Rate 弹跳关键帧、Carousel 时长（.35s 与 .25s）及控件获得焦点时的按键、四条缓动曲线、Chart 在 Escape 后的焦点环与指针点击恢复操作后残留的焦点、首页图标浮动周期、Progress 示例滑块的光晕。保留的差异登记于[设计文档](DESIGN.md#behaviour-differences-400)。本次对照未定论的：默认 Button 悬停与按下的墨色与参考的差别、Input 焦点边框与 danger 按下色（认为属于无障碍颜色规则，未重新测量）、Drawer 圆角缓动、Progress 示例重新启用的时间（在被节流的隐藏页面中测得）。三处残余偏移已查明并修复：Gallery 文字画在整设备像素上（第二条 Upload 提示曾低 1px）；NoData 默认标题使用参考基线，换行内容平衡换行；Chart 说明使用 20.390625px 行高（375 宽度下连续图表的滚动条曾累计偏 1–2px）。在新采集上，Upload 提示、NoData 标题与说明、375 宽度 chart-column 的滚动条与参考落在相同像素行；Progress 说明此前已一致；字形边缘因文字光栅化仍有至多 1px 的差别。`tool/verify.py --builds`、`example/integration_test` 的六个断言入口与采集（839 个 PNG 文件，无布局异常）在该状态下于 Windows 引擎上通过（保持显示器开启）；除上述区域外，新帧未逐张查看。状态不变。

2026-11-23 参考固定版本由 4.0.0 移至 4.0.1（`docs/reference-gallery.json`）。完整阅读了上游差异 `v4.0.0...v4.0.1`（4 个提交、26 个文件）：没有改动任何演示页和组件样式。打包、服务端渲染与 React 版本相关的修复在本库没有对应物。已采纳并由宿主测试固定：`IslandSelect.uncontrolled`，Calendar 日期单元、Pagination 每页条数按钮与 Upload 触发器的名称，以及 Notification 的角色。四项登记于[设计文档](DESIGN.md#behaviour-differences-400)（挂载前占位、Web 以外平台的通知角色、Select 的 `className`/`style`、字体 `unicode-range` 拆分）。Web 上的角色没有测试覆盖（浏览器测试框架在本工作站未能启动），只在发布版 Web 构建的 DOM 中读过一次：错误通知为 `role="alert"`，普通通知为 `role="status"`。未运行读屏软件，可点击通知的角色未读取。上文的逐页对照是针对线上站点与 4.0.0 源码进行的，未重做；由于差异不涉及任何页面，清单中的提交号为手工更新。`tool/verify.py --builds` 在该状态下通过；Windows 引擎的六个断言入口已于 2026-11-23 在该状态下重跑并通过，数量与上一轮相同（1、37、27、43 且跳过 1、2、90 且跳过 4），其中包含因 Pagination 新名称被修改的入口。截图采集未重跑。状态不变。

2026-11-24 参考固定版本移至上游 main（v4.0.1 标签之后 6 个提交，尚未发布，见 `docs/reference-gallery.json`），清单含 64 个路由。已采纳：Scrollbar 组件及其页面，以及仅从首页进入时才播放的 Skill 页入场动画。Scrollbar 页面尚未出现在线上站点，因此仅依据上游源码与样式实现：没有并排截图，其布局、滑块长度规则与最小滑块长度均未观察。组件与页面由宿主测试固定；页面在发布版 Web 构建中以 1440 宽打开过一次，看到了四个分区、六个滚动区与滑块。悬停、拖动、滚轮锁定与键盘滚动仅有宿主测试，未在浏览器或 Windows 引擎上操作。`tool/verify.py --builds` 在该状态下通过（Web 构建、Windows 构建与 Windows Gallery 流程）；其余五个 Windows 引擎入口与截图采集未重跑。未采纳：naive-icons 1.17.0（见[设计文档](DESIGN.md#behaviour-differences-400)）。Web 以外平台的错误通知仍无法抢先播报：SDK 文档说明播报的 assertiveness 仅 Web 支持。状态不变。

2026-11-25 在本地由固定提交构建了上游演示站，并在 Chrome 157、1440 宽下把 Scrollbar 页面与发布版 Web 构建并排比较，两边施加相同的指针、滚轮与按键输入。发现并修正：示例行文字原为 14px，现为 16px、行高 25px（行高 44px，横向区高 67px）；Home 与 End 在 Web 上无效；指针按下后也显示焦点环。修正后六个滚动区、内容与滚动范围、滑块长度及其在静止、滚轮一步、到底和拖动后的位置逐像素一致或相差不超过 1px；悬停色相同，静止色为已登记差异。滚轮锁定在两边都成立。已登记差异：翻页与方向键步长、焦点环（见[设计文档](DESIGN.md#behaviour-differences-400)）。未比较：375 宽、`both` 方向（参考页面没有该示例）、深色主题、触摸输入，以及 Chrome 以外的浏览器。naive-icons 1.17.0 已导入（936 个图标）；新增 228 个图标的配色结果仅为实测，其中 42 项角色与 `rope` 图标按 2026-11-25 的所有者决定保留上游配色，未认证（见[维护说明](MAINTENANCE.md)）。在该状态下 `tool/verify.py --builds` 通过，六个 Windows 引擎入口在保持显示器开启的条件下重跑并通过（gallery、select_button_followup、motion_coverage、catalog_geometry_native、english_copy、tag_close）；截图采集未重跑，且没有 Windows 引擎入口覆盖 Scrollbar 的悬停、拖动、滚轮与按键，这些只在 Chrome 中操作过。状态不变。

0.4.0 的无障碍与性能改动（2026-11-25）引入了参考实现没有的行为；每一项都是所有者决定（见[设计文档](DESIGN.md#owner-decisions-2026-11-25)），均不构成一致性结论。在该状态下 `tool/verify.py --builds` 通过，六个 Windows 引擎入口在保持显示器开启的条件下重跑并通过（gallery、select_button_followup、motion_coverage、catalog_geometry_native、english_copy、tag_close）。未验证：性能改动没有在设备上做性能分析；绘制改动（Chart 图层范围与重绘规则、点阵背景、sprinkles）没有与参考逐像素比较，截图采集未重跑；键盘、文字缩放、减少动态效果与从右到左的改动只有组件测试覆盖，没有经过读屏器或人工走查。状态不变。

## Reference comparison (4.1.1 round) / 参考对比（4.1.1 轮，2026-12-24）

Compared a local build of the 4.1.1 demo with a local release web build of this Gallery, side by side in headless Chrome at 1440x1000 and partly at 375x812, in still states. The differences found were then checked against the reference source and computed styles, not against the screenshots alone. This is a list of what was looked at, not a parity claim.

- Closed: the Icon row pitch (138px), the word cloud and ring centre baselines, the Home version badge height, the Table hobby pills, the fill of an active candle tool, the underline offset of the chart links, the required mark in the Chart and Scrollbar API tables, the Scrollbar thumb at rounded corners, the lines of the default Chart tooltip, the 查看数据 marker, the focus left behind after the last undo by pointer, and the gap between an Input prefix and its text. After the changes, the word cloud, the ring, a locked column tooltip, the toolbar, the links, the pills and the scrollbar were looked at again in a new local web build at 1440x1000; the others are held by tests only.
- Not a difference: the Select option pitch is 41px in both.
- Open at the time, read from screenshots: the Tabs state dot about 1px lower, the Home title block about 7px higher with its subtitle lines about 2px further apart, and text up to 1px off vertically on several pages. Measured and followed up in 0.5.1, below; the cause first written here for the dot (a system font) was wrong.
- Not covered: the dark theme, the Windows build, touch input, motion, and on the 39 lower-priority routes their popups, code blocks and API tables.

以 4.1.1 示例的本地构建对照本 Gallery 的本地 Web release 构建，在无头 Chrome 中并排比较静止状态，视口 1440x1000，部分为 375x812；发现的差异再以参考源码与计算样式核对，不只凭截图。以下仅列出看过的范围，不声明与参考一致。

- 已关闭：图标行距（138px）、词云与环形图中心文字基线、首页版本徽标高度、表格爱好标签、已启用 K 线工具的填色、图表链接下划线偏移、Chart 与 Scrollbar API 表必填标记、滚动条滑块在圆角处的端头、图表默认提示框的行高、“查看数据”三角标记、用指针撤销最后一条趋势线后残留的焦点、输入框前缀与文字的间距。修改后在新的本地 Web 构建中以 1440x1000 复看了词云、环形图、锁定的柱状图提示框、工具栏、链接、爱好标签和滚动条；其余仅由测试保证。
- 并非差异：两边 Select 选项间距均为 41px。
- 当时未关闭（读自截图）：Tabs 状态圆点约低 1px；首页标题整体约高 7px，副标题行距约大 2px；多个页面的文字有不超过 1px 的纵向偏差。0.5.1 已测量并跟进，见下节；此处原先写的圆点原因（系统字体）有误。
- 未覆盖：深色主题、Windows 构建、触摸输入、动效，以及 39 个低优先级路由的弹层、代码块与 API 表。

## Reference 4.1.2 fixes checked at 0.5.9 / 核对参考 4.1.2 的修复（0.5.9，2026-12-27）

The reference tag v4.1.2 (2026-12-24) changes 31 source files and adds about 85 tests, nearly all for behaviour. Its appearance was not compared again; the Gallery comparison stays at 4.1.1. Method: for every added reference test, decide from this library's code whether the situation can arise through the public API; if so, write a widget test that fails when the defect is present and run it. Results by group (new tests, then how many failed before the fixes):

| Group | New tests | Failed before | Not applicable here |
|---|---|---|---|
| Form, Button | 40 | 7 | regex `lastIndex`, rule factories, nested paths, `setFields`, Suspense |
| Upload, Notification, Tabs, Radio, Time, Loading, Table | 30 | 6 | XMLHttpRequest steps, StrictMode, fixed columns (no such feature) |
| DatePicker, TimePicker | 17 | 9 | none |
| Modal, Drawer, Image, Select, Pagination, shared panel | 86 | 35 | Suspense, server rendering, `visualViewport`, implicit form submit on Enter |

All of them pass after the fixes listed in the changelog, with the 958 earlier library tests. Two of the new tests were corrected rather than the library: one asserted the old "out of date" result for a replaced validator, one laid its fields out wider than the modal it put them in.

Limits. The tests were written from the reference's tests and source; the reference was not run. A passing test written after the fact was not shown to fail on a defect that was never present. Nothing here was looked at in a browser or in the Windows build. Differences found and left are listed in the changelog under "Found, not changed".

中文摘要：参考 v4.1.2 几乎全是行为修复。对其新增的约 85 个测试逐条判断在本库能否发生；能发生的写成测试并运行，失败的已修复，共新增 173 个测试并保留。未在浏览器与 Windows 构建中查看；参考的行为取自其测试与源码，未实际运行。发现但未改的差异见变更记录。

## Text lines at 0.5.11 / 文字行（0.5.11，2026-12-28）

Follow-up of the "still off" list of 0.5.10, measured the same way (`tool/measure_text_offsets.mjs`, headless Chrome on Windows, 1440x3000, pixel ratio 1, light theme, 66 routes, reference v4.1.1, `--wasm` release builds; before is 0.5.10). Both the Gallery and the library changed. No public API changed.

| Lines | 0.5.10 at 0 | 0.5.11 at 0 |
|---|---|---|
| All counted, 4607 | 3494 | 4221 (4440 of 4604 in the later run with the CodeBlock lines, see below) |
| The 19 chart routes and the chart overview, 2423 | 1797 | 2421 |
| Calendar, 175 | 46 | 142 |
| Countdown, 304 | 183 | 249 |
| Time, 41 | 15 | 40 |
| Skill, 78 | 56 | 74 |
| Form, 46 | 37 | 46 |
| Icon, 224 | 221 | 8 (224 in the later run) |

Every other route has all of its counted lines at 0, among them TimePicker, DatePicker, Background, Upload, Tooltip, Cursor, Skeleton, Badge, Carousel and CountUp.

- Rule kept in this round: a text position comes from the font size, the line height and the font's metrics, or from a value written in the reference's CSS. No number is entered to make a measurement read 0. The hand-entered baselines the Gallery still had after 0.5.10 are gone (`galleryLine(<line>, <baseline>)` is called only by the helpers in `example/lib/shared/theme.dart`); lines are written as font size and line height (`galleryCssLine`, `galleryTextLine`, `galleryNormalLine`), with the metrics of the font the reference uses there (Nunito, Noto Sans SC, GROBOLD, Consolas, Microsoft YaHei, Arial, NSimSun), each read from the font file.
- Gallery, cause of most of it: a line one pixel shorter or taller than the reference's moved everything under it. Captions (`StoryLabel`), API table rows (the 1px rule now takes space and cells are `line-height: normal`), the status lines of the picker pages, the Upload drag area and other page texts now take the browser's line.
- Library: Calendar (day numbers, weekday row, 今天, "+N", event bars), Time (game date, capsule), Badge and Avatar text in a size of its own, Pagination jumper texts, Countdown and CountUp (prefix, separators, digits, affixes; the 1.5px plate border on the device pixel grid), Upload file name, size and percentage, the Progress value, the Carousel control, text fields (one line of the primary font, as the editor inside `<input>`), chart titles, legends, summaries, hints, axis and table text (the plot starts on a whole pixel and each text baseline is rounded, as SVG text is).
- Form: a horizontal label shares the first baseline of its control, as `align-items: baseline` does; a control without text gives the bottom edge of its box (observed in Chrome with the reference's CSS). The label was placed by a fixed 8px.
- Disabled-state opacity no longer keeps an enabled control behind a layer of its own. A label is set on a whole pixel of where it is; behind such a layer it was not painted again when layout moved the control by a fraction of a pixel.
- Outer sizes that changed, each to the reference's: text fields with CJK or mixed text 32/40/48 (were 33/41/50); the Calendar 今天 button 28 (27); bordered Countdown and CountUp plates 39.2 at pixel ratio 1 (40); the Progress value no longer grows a bar (upload bar 14, was 16); an open chart data table is 1px taller per row (the row rule); the game Time block follows `line-height: normal` of its date; Upload file names, Pagination page-size options, the Countdown prefix and Carousel captions are `normal` lines instead of an inherited 1.5.
- **CodeBlock lines, fixed afterwards (2026-12-29).** The reference's code lines are 14px x 1.7 = 23.8px (23.796875 in Blink's 1/64px); one Flutter paragraph sets each of its lines on a whole 24px, so a block was 0.2px per line too tall and the Icon page's grid, under a three-line block, 1px low. Every code line is now a paragraph of its own in the same line box the labels use, so a block is its line count x 23.796875 tall and each baseline is on a whole pixel. The lines are one selection: dragging over several lines selects them, and the copied text has the line breaks of the source. Measured again against the build before it: 4440 of 4604 counted lines at 0 (4225 in that run for the build before), Icon 224 of 224, no route lost a comparable line (one line on Progress moved, under a code sample whose line count differs from the reference's; one animating Countdown digit). In three blocks compared by pixel row (Icon, Skill, CodeBlock pages) the bottoms of the code lines are on the reference's rows. A drag selection over five lines was looked at in the built-in browser. `test/code_block_selection_test.dart` covers the pitch, the block height and the copied text; both fail without the change. Tests that read the code through the former single text field now read the line paragraphs (`test/support/code_block_lines.dart`); no assertion was removed. Not checked: touch selection handles, a screen reader (each line is now a text node of its own).
- 238 lines went from 0 to another value (in the first run, before the CodeBlock change): 213 on Icon, 15 on Countdown (digits animating while measured), 10 on Calendar (single day numbers at -1 next to others at 0 on the same row; not traced further).
- Still off:
  - Scrollbar and BackTop pages: the demo content differs from the reference's (line counts), so text sits 4 to 5px off there.
  - Tag "hot" (+1: an icon beside the text, aligned to the x-height in the reference), Switch "OFF" (-1), Rate "/ 10" (-1), single digits in Pagination and Table (-1, the glyph's top row is fainter than Chrome's), four lines on Skill, one each on Time, Progress, chart-gauge and chart-funnel.
  - A label behind a repaint boundary made by the application (a list item, for one) keeps the pixel correction of its last paint when layout moves it by a fraction of a pixel, until it is painted again. A check after every frame was written and withdrawn: it costs work on every frame and failed the existing guard that a settled chart is not measured.
- One measured value: the Tooltip page's focus input is 195px wide. The reference `<input>` sets no width; this is the width Chrome gives a text input of the default `size` in that font, read from the reference page.
- The Form page's `monospace` line and the Icon names use NSimSun and Consolas metrics: what Chrome resolves those CSS families to on the Chinese Windows system measured on. Another system resolves them differently.
- Tests: `test/label_line_box_test.dart` (15 tests, Latin and CJK) covers the library lines, the form baseline and the label's intrinsic height; `test/chart_label_baseline_test.dart` the chart texts; `test/moved_label_test.dart` a button moved by a fraction of a pixel; `example/test/gallery_line_test.dart` the Gallery helpers. Each was run against the code without its fix and failed, except the Countdown prefix check, which was added afterwards. Existing tests whose premise changed: the plate border is asserted through the theme's device-pixel width; Upload gaps are measured from the line box; two finders accept the new opacity widget. No assertion was removed. Library 1151 and Gallery 401 tests pass.
- Review: the whole change was read by an independent reviewer. Of its findings, fixed: the per-frame position check (withdrawn), the form label beside help text, the label's intrinsic height, seven Gallery lines written as computed numbers, a fixed height on the Skill page that did not follow the text scale. Not changed: Gallery text and multi-line chart text snap after transforms and scrolling where a label snaps before them; a label under a fractional translation is snapped after it.
- Looked at: the Form, Calendar, Countdown and Button pages of this build, top of each page, in the app's built-in browser; nothing clipped or displaced. Agreement with the reference rests on the measurement.
- Not verified: the script build (`dart2js`), reference 4.1.2, the Windows desktop build, a real phone, Firefox, Safari, other pixel ratios, the dark theme, the 375px layout, text below 3000px of a page.

0.5.10“仍有偏差”清单的跟进，测量方法相同（`tool/measure_text_offsets.mjs`，Windows 无头 Chrome，1440x3000，像素比 1，浅色，66 个路由，参考 v4.1.1，`--wasm` release 构建；修改前为 0.5.10）。Gallery 与库都有改动，公共 API 未变。

- 结果见上表：统计的 4607 行中偏移为 0 的由 3494 行增至 4221 行；图表路由 2423 行中 2421 行为 0。除表中所列外，其余路由统计到的行全部为 0。
- 本轮守住的规则：文字位置只能来自字号、行高与字体度量，或参考 CSS 中写明的值；不为了让测量读数为 0 而填数。0.5.10 之后 Gallery 仍有的手填基线已全部去掉；行只写字号与行高，度量取自参考在该处实际使用的字体（Nunito、Noto Sans SC、GROBOLD、Consolas、微软雅黑、Arial、NSimSun），均从字体文件读出。
- Gallery 的主要原因：某一行比参考高或矮 1px，其下内容全部随之错开。说明文字、API 表格行（1px 分隔线现在占高度，单元格为 `line-height: normal`）、选择器页的状态行、Upload 拖拽区等现在采用浏览器的行盒。
- 库：Calendar（日期数字、星期行、今天、“+N”、事件条）、Time（游戏日期、胶囊）、Badge 与 Avatar 中自带字号的文字、Pagination 跳转文字、Countdown 与 CountUp（前缀、分隔符、数字、单位；1.5px 边框落在设备像素上）、Upload 文件名、大小与百分比、Progress 数值、Carousel 控制按钮、输入框（按主字体的一行，与 `<input>` 内的编辑区一致）、图表标题、图例、摘要、提示、坐标轴与表格文字。
- Form：横向布局的标签与控件共用首行基线（`align-items: baseline`）；没有文字的控件以其盒子下沿为基线（按参考 CSS 在 Chrome 中实测）。原先标签靠固定的 8px 定位。
- 禁用态的透明度不再让启用状态的控件独占一层。标签按所在位置落在整像素上；独占一层时，布局把控件挪动小数像素后标签不会重画。
- 改变的外框尺寸（均改为参考的值）：含中文的输入框 32/40/48（原 33/41/50）；Calendar “今天”按钮 28（原 27）；带边框的 Countdown、CountUp 数字牌在像素比 1 时为 39.2（原 40）；Progress 数值不再撑高进度条（上传条 14，原 16）；展开的图表数据表每行高 1px（分隔线）；游戏 Time 块按日期的 `line-height: normal`；Upload 文件名、Pagination 每页条数选项、Countdown 前缀、Carousel 说明由继承的 1.5 改为 `normal` 行。
- **CodeBlock 行距，随后已修（2026-12-29）。** 参考的代码行为 14px x 1.7 = 23.8px（Blink 的 1/64px 单位下为 23.796875）；Flutter 的一个段落把每一行放在整 24px 上，代码块每行高出 0.2px，Icon 页在三行代码块下方的图标网格因此低 1px。现在每一行代码是一个独立段落，使用与标签相同的行盒，代码块高度为行数 x 23.796875，每条基线落在整像素上。各行属于同一个选区：可以跨行拖选，复制出的文字带有源码的换行。与改动前的构建重新对照测量：统计的 4604 行中 4440 行为 0（同一次测量中改动前为 4225），Icon 224 行全部为 0，没有路由丢失可比的行（Progress 有一行移动，位于一段行数与参考不同的示例代码之下；Countdown 有一个正在跳动的数字）。按像素行对照了三个代码块（Icon、Skill、CodeBlock 页），代码行的下沿与参考在同一行。在内置浏览器中查看了一次跨五行的拖选。`test/code_block_selection_test.dart` 覆盖行距、代码块高度与复制出的文字，撤掉改动后两条都失败。原先通过单个文本框读取代码的测试改为读取各行段落（`test/support/code_block_lines.dart`），没有删除断言。未检查：触屏的选择手柄、读屏（现在每行是一个独立文本节点）。
- 238 行由 0 变为非 0（第一次测量，CodeBlock 改动之前）：Icon 213 行，Countdown 15 行（测量时数字在动），Calendar 10 行（同一行里个别日期数字为 -1，未进一步追查）。
- 仍有偏差：
  - Scrollbar 与 BackTop 页：示例内容与参考不同（行数不同），该处文字相差 4 至 5px。
  - Tag “hot”（+1）、Switch “OFF”（-1）、Rate “/ 10”（-1）、Pagination 与 Table 中个别数字（-1，字形最上一行比 Chrome 淡）、Skill 页 4 行，Time、Progress、chart-gauge、chart-funnel 各 1 行。
  - 位于应用自建重绘边界之后的标签（例如列表项），在布局把它挪动小数像素后，会保留上次绘制时的像素修正，直到下次重画。写过一个每帧之后检查位置的机制并已撤回：它每帧都有开销，并使“静止的图表不再被测量”这条既有测试失败。
- 一处实测值：Tooltip 页聚焦输入框宽 195px。参考的 `<input>` 没有设宽度，这是 Chrome 给默认 `size` 文本框的宽度，读自参考页面。
- Form 页的 `monospace` 行与 Icon 名称使用 NSimSun、Consolas 的度量，即测量所用的中文 Windows 上 Chrome 对这两个 CSS 字体族的解析结果；其他系统解析不同。
- 测试：`test/label_line_box_test.dart`（15 条，中英文）覆盖库内各行、表单基线与标签固有高度；`test/chart_label_baseline_test.dart` 覆盖图表文字；`test/moved_label_test.dart` 覆盖被挪动小数像素的按钮；`example/test/gallery_line_test.dart` 覆盖 Gallery 辅助函数。每条都在去掉对应修复后运行并失败（Countdown 前缀一项是之后补的，未做此检查）。前提改变的既有测试：数字牌边框改用主题的设备像素宽度断言；Upload 间距改从行盒量；两处查找器接受新的透明度部件。没有删除断言。库 1151 条、Gallery 401 条测试通过。
- 审核：全部改动由独立审核通读。其意见中已修：每帧位置检查（撤回）、帮助文字旁的表单标签、标签固有高度、Gallery 中 7 处写成计算结果的行、Skill 页不随文字缩放的固定高度。未改：Gallery 文字与多行图表文字在变换、滚动之后取整，而标签在其之前取整；位于小数平移之下的标签在平移之后取整。
- 已查看：在应用内置浏览器中打开了本构建的 Form、Calendar、Countdown、Button 四页（页面顶部），没有裁切或错位。与参考是否一致以测量为据。
- 未验证：脚本构建（`dart2js`）、参考 4.1.2、Windows 桌面构建、真机手机、Firefox、Safari、其他像素比、深色主题、375px 布局、页面 3000px 以下的文字。

## Component text offsets at 0.5.10 / 组件文字偏差（0.5.10，2026-12-28）

Follow-up of the open item of 0.5.1. Measured with `tool/measure_text_offsets.mjs` in headless Chrome on Windows at 1440x3000, device pixel ratio 1, light theme, 66 routes: each line of text is located in the reference page (a local build of the reference demo at v4.1.1) and the same line is searched for in a screenshot of this Gallery, 7px up and down. "Shift" is this Gallery minus the reference in whole pixels, positive is lower. Counted: lines found with a fit of 0.85 or more in both builds, code samples and API tables left out (they differ by design). Before is the 0.5.9 build, after is this one, both `--wasm` release builds.

Cause, as found at 0.5.1 and confirmed here: Chrome rounds the primary font's ascent and descent to whole pixels, floors the half-leading and puts the baseline on a whole pixel whatever font draws the glyphs; Flutter adds fractions and lets a CJK fallback font lower the line. Labels inside components now get the browser's line box from one internal widget, with the baseline derived from font metrics (no fixed offsets): Title, Button, Tag, Avatar, Badge, Switch, Checkbox and Radio labels, Select and picker values, Pagination, Table header and cells, Progress, Form labels, the Time clock, the CodeBlock copy button and Upload labels. A checkbox label inside a Form takes the Form's line height, as CSS inheritance does. No public API changed.

| Lines | 0.5.9 at 0 | 0.5.10 at 0 |
|---|---|---|
| All counted, 4845 | 2885 | 3631 |
| Outside the chart routes, 2403 | 1337 | 1834 |
| Chart routes, 2442 | 1548 | 1797 |

| Text | Lines | 0.5.9 | 0.5.10 |
|---|---|---|---|
| 28px page title | 42 | all +1 | all 0 |
| `IslandTitle` text, Title page | 26 | 23 at +3, 3 at +1 to +2 | all 0 |
| Tag text | 79 | 22 at 0 | 73 at 0 |
| Button labels, Button page | 21 | 2 at 0 | 19 at 0 |
| Radio and Checkbox pages | 80 | 42 at 0 | all 0 |
| Avatar page | 20 | 10 at 0 | all 0 |
| Select value and placeholder | 8 | all +1 | all 0 |
| Tabs page, with the panel text | 47 | 38 at 0 | all 0 |
| Notification page | 42 | 2 at 0 | all 0 |
| Form page | 42 | 13 at 0 | 33 at 0 |
| Table page | 61 | 27 at 0 | 55 at 0 |
| Badge page | 58 | 46 at 0 | 56 at 0 |
| Pagination items and totals | 45 | 9 at 0 | 39 at 0 |
| CodeBlock copy button | 27 | none at 0 | 22 at 0 |
| "使用示例" label over code | 26 | none at 0 | 20 at 0 |

- One outer size changed: a Select whose value has no CJK character is 39px tall, as in the reference (19px line, 8px padding, 2px border; it has no fixed height); it was 41px. Tag, Button, Checkbox, Title and DatePicker heights were compared before and after and are unchanged. The copy button sits 12px inside the block's outer edge as in the reference; it was 12px inside the 1px border.
- Both renderers: on eight routes (Button, Select, Radio, Checkbox, Avatar, Title, Tabs, Tag; 446 lines) the script build and the WebAssembly build give the same shift on every line, 418 at 0 (0.5.9 script build: 209).
- Reference 4.1.2: on seven routes (Button, Select, Radio, Avatar, Title, Tabs, Table) the shifts against a build of v4.1.2 equal those against v4.1.1 on all but one of 334 lines. The other routes were not compared with 4.1.2.
- 228 lines went from 0 to another value, 192 of them on chart routes, nearly all to -1. Where examined (chart-line, chart-candle, chart-word, Upload, DatePicker) the page there already sat a pixel higher than the reference, after a block whose height is a fraction of a pixel, and the text error of +1 had hidden it; the top of the same pages went from +1 to 0. The rest (Countdown, Pagination, Table, Form, Badge, Progress, CountUp; 36 lines) were not each traced.
- Still off, not fixed: Calendar day numbers, week cells and month labels (+1 to +3, 130 of 175 lines); the Time page from the game clock down (+1 to +2); DatePicker and TimePicker values lower on their pages (+1 or -1, 16 of 25 lines); Tooltip content (+1); Countdown and CountUp (digits are animating while measured, so their numbers are not reliable); Upload below the drag area (-1); Background, Skill, Cursor, Switch "OFF" and Rate "/ 10" captions in the Gallery (1 to 2); the sidebar title (-2, a different font face) and its NEW badge (+1, measured while it pulses); Scrollbar and BackTop pages, where the layout differs by 3 to 7px; chart texts (-1 to -2 on about a quarter of the lines; the reference draws them as SVG text).
- Tests: `test/label_line_box_test.dart` asserts the baseline of Button, Title, Tag, Avatar, Badge and Checkbox labels against the component box with Latin and CJK text, at text scale 2 and inside a Form; with the shift disabled, five of its six tests fail. Library 1137 and Gallery 398 tests pass.
- Looked at: the Button, Title, Select, Radio, Avatar and Tabs pages of this build were opened in the app's built-in browser, and the same six pages were captured in the Windows engine (`integration_test/catalog_visual_test.dart`, 1440x1000, top of each page): labels sit in the middle of their boxes and nothing is clipped or displaced. Agreement with the reference rests on the measurement above, not on a comparison by eye.
- Not verified: a real phone, Firefox, Safari, other device pixel ratios, Chrome on another system (the baseline rule above is Chrome on Windows), the dark theme, text below 3000px of a page, and the 375px layout.

0.5.1 遗留项的跟进。用 `tool/measure_text_offsets.mjs` 在 Windows 的无头 Chrome 中测量：视口 1440x3000，设备像素比 1，浅色主题，66 个路由。先在参考页面（参考仓库 v4.1.1 的本地构建）里定位每一行文字，再在本 Gallery 的截图中上下 7px 内寻找同一行。“偏移”为本 Gallery 减参考的整像素差，正数为偏低。只统计两个构建中吻合度都不低于 0.85 的行；代码示例与 API 表按设计不同，不计入。修改前为 0.5.9 构建，修改后为本版，均为 `--wasm` release 构建。

原因与 0.5.1 查明的一致：Chrome 把主字体的上沿、下沿取整，半行距向下取整，无论由哪种字体绘制，基线都落在整像素上；Flutter 以小数相加，中文回退字体会把整行压低。组件内的标签现在统一由一个内部部件套用浏览器的行盒，基线由字体度量算出，没有写死的偏移：Title、Button、Tag、Avatar、Badge、Switch、Checkbox 与 Radio 标签、Select 与选择器的值、Pagination、Table 表头与单元格、Progress、Form 标签、Time 时钟、CodeBlock 复制按钮、Upload 标签。Form 内的复选框标签沿用 Form 的行高，与 CSS 继承一致。公共 API 未变。

- 结果见上表：统计的 4845 行中偏移为 0 的由 2885 行增至 3631 行；图表以外 2403 行中由 1337 行增至 1834 行。
- 有一个外框尺寸变了：值里没有中文的 Select 高 39px，与参考一致（原为 41px）。Tag、Button、Checkbox、Title、DatePicker 的高度前后对比未变。复制按钮改为距代码块外沿 12px，与参考一致。
- 两种渲染器：在 8 个路由的 446 行上，脚本构建与 WebAssembly 构建逐行偏移相同，418 行为 0（0.5.9 脚本构建为 209 行）。
- 参考 4.1.2：在 7 个路由上，对 v4.1.2 构建的偏移与对 v4.1.1 的相比，334 行中只有 1 行不同；其余路由未与 4.1.2 对比。
- 有 228 行由 0 变为非 0，其中 192 行在图表路由，几乎都变为 -1。已查看的页面（chart-line、chart-candle、chart-word、Upload、DatePicker）中，该处页面原本就比参考高 1px（上方有高度为小数的块），之前被文字 +1 的误差抵消；同一页面上半部分由 +1 变为 0。其余 36 行（Countdown、Pagination、Table、Form、Badge、Progress、CountUp）没有逐行追查。
- 仍有偏差、未修：Calendar 的日期数字、星期与月份（+1 至 +3，175 行中 130 行）；Time 页自游戏时钟以下（+1 至 +2）；DatePicker、TimePicker 页面靠下的值（+1 或 -1，25 行中 16 行）；Tooltip 内容（+1）；Countdown 与 CountUp（测量时数字在动，数值不可靠）；Upload 拖拽区以下（-1）；Gallery 中 Background、Skill、Cursor、Switch “OFF”、Rate “/ 10” 的说明文字（1 至 2）；侧栏标题（-2，字体不同）与 NEW 徽章（+1，测量时在跳动）；Scrollbar 与 BackTop 页面布局相差 3 至 7px；图表文字（约四分之一的行为 -1 至 -2，参考以 SVG 文本绘制）。
- 测试：`test/label_line_box_test.dart` 以中英文、文字缩放 2 倍及 Form 内的情形断言各标签基线相对组件框的位置；关闭位移后 6 条中 5 条失败。库 1137 条、Gallery 398 条测试通过。
- 已查看：在应用内置浏览器中打开了本构建的 Button、Title、Select、Radio、Avatar、Tabs 六页，并在 Windows 引擎中截取了同样六页（`integration_test/catalog_visual_test.dart`，1440x1000，页面顶部）：标签位于各自框的中间，没有被裁切或错位。与参考是否一致以上面的测量为据，不是目视对比。
- 未验证：真机手机、Firefox、Safari、其他设备像素比、其他系统上的 Chrome、深色主题、页面 3000px 以下的文字、375px 布局。

## Offsets follow-up at 0.5.1 / 偏差跟进（0.5.1，2026-12-25）

Measured in headless Chrome at 1440x1000, device pixel ratio 1, light theme: the reference from its DOM boxes and computed styles, this Gallery from pixel rows of screenshots of a local release web build and from widget tests. "Shift" is this Gallery minus the reference in whole pixels.

- Home, closed at 1440: the title top went from 369.0 to the reference 371.11, the subtitle from a 31px line pitch to the reference 28.89px (17px at line-height 1.7), the button top from 603.0 to 600.89, the version badge text from -5 to 0. The subtitle lines were plain paragraphs, which size a mixed Latin and CJK line at 31px; the title baseline followed the font's hhea metrics where Chrome on Windows uses 59/12 at 60px. That baseline is what Chrome on Windows gives and may differ on another system. Left: at 375 wide the first title line is still 1 to 2px high (was 7), the second title line reads between -1 and 0 at 1440, and the button label is 1px low.
- Tabs state dot, closed: 0 on every dot in view, selected or not (was +1). With network access the reference draws `●` and `○` from the Noto Sans SC web font in a 16px line with the baseline 4px under the row centre; this library had a 14px box with the baseline 4.6px under it.
- Gallery captions, closed: about 190 texts on 38 routes other than the charts went from -1 to 0. Their forced struts split the leading in proportion, where Chrome uses whole-pixel ascents and a floored half-leading. One text went from 0 to +1 and stays (Skill 快速开始).
- Followed up at 0.5.10 (see the section above); as measured then, component text low against the reference: +1 Select values and placeholders, 14px Radio labels, the 28px page title and small tags; +1 to +2 Button labels and Avatar text; +2 Tabs panel text; +3 the 20px `IslandTitle` text in its three variants. Each component sets its own text, so there is no single place to change; this is scheduled with the verification round. Also open, high against the reference: the sidebar title (-2), the Cursor page box text (-2), the Pagination total (-1) and a few Upload and CountUp captions at fractional positions.
- Seen in the browser for the first time, matching the reference: the Input prefix gap (icon at x 337, text at 365 on both), the Icon row pitch (138px, three rows at 0 shift), and no focus outline on the next key after the last trend line is undone by pointer.
- Volume bars are opaque ([DESIGN](DESIGN.md#measured-color-differences)); checked by a test in both themes, not looked at in the browser.
- Not covered: the dark theme, the Windows build, other browsers and pixel ratios, the 19 chart routes and the date-picker, time-picker, calendar, loading, tooltip and time pages in the text sweep, and the BackTop panel text.

在无头 Chrome 中测量，视口 1440x1000，设备像素比 1，浅色主题：参考取自 DOM 盒与计算样式，本 Gallery 取自本地 Web release 构建截图的像素行与组件测试。“偏移”为本 Gallery 减参考的整像素差。

- 首页（1440 下已关闭）：标题顶部由 369.0 改为参考的 371.11，副标题行距由 31px 改为参考的 28.89px，按钮顶部由 603.0 改为 600.89，版本徽标文字由 -5 改为 0。该标题基线是 Windows 上 Chrome 的结果，其他系统可能不同。仍有：375 宽时标题首行仍高 1 至 2px（原为 7），1440 下标题第二行介于 -1 与 0，按钮文字低 1px。
- Tabs 状态圆点（已关闭）：可见圆点偏移均为 0（原为 +1）。联网时参考以 Noto Sans SC 网络字体绘制 `●`、`○`，行高 16px，基线在行中心下 4px。
- Gallery 说明文字（已关闭）：图表以外 38 个路由约 190 处文字由 -1 改为 0；一处由 0 变为 +1 并保留（Skill“快速开始”）。
- 已在 0.5.10 跟进（见上一节）；当时测得组件文字偏低：Select 值与占位、14px Radio 文字、28px 页标题、小标签 +1；Button 文字、Avatar 文字 +1 至 +2；Tabs 面板文字 +2；20px `IslandTitle` 三种样式 +3。各组件各自排版文字，没有单一修改点，安排在补验证一轮处理。另有偏高：侧栏标题（-2）、Cursor 页框内文字（-2）、Pagination 总数（-1）及少数 Upload、CountUp 说明。
- 首次在浏览器中查看且与参考相符：输入框前缀间距、图标行距、用指针撤销最后一条趋势线后下一次按键不出现焦点轮廓。
- 成交量柱改为不透明，仅由两种主题下的测试检查，未在浏览器中查看。
- 未覆盖：深色主题、Windows 构建、其他浏览器与像素比、文字比对中的 19 个图表路由与 date-picker、time-picker、calendar、loading、tooltip、time 页面，以及 BackTop 面板文字。

## Idle frames at 0.5.2 / 静止时的帧数（0.5.2，2026-12-25）

Superseded at 0.5.8: the badge pulse advances every frame again (see the close-out section), so the saving below no longer holds for pages that show the sidebar. The record is kept as measured. / 0.5.8 起已被取代：徽标呼吸恢复每帧推进（见收尾一节），下面的节省对显示侧栏的页面不再成立。记录按当时的测量保留。

Measured after 0.5.8 (2026-12-27; one run, 65 routes, still pages, headless Chrome on a 144 Hz display, the 0.5.6 and 0.5.8 WebAssembly builds in alternating batches): component pages draw about 130 to 144 frames a second where the stepped pulse drew 20. A frame costs the same (median build plus raster 1.5 against 1.4 ms), so a still page spends roughly 0.2 s of every second drawing instead of 0.03 s; frames over 8 ms in the sample went from 12 to 134. / 0.5.8 之后的测量（一轮，65 个路由，静止页面，144 Hz 显示器上的无头 Chrome，0.5.6 与 0.5.8 的 WebAssembly 构建交替分批）：组件页每秒绘制约 130 至 144 帧，分步呼吸时为 20 帧。单帧开销不变（构建加栅格中位数 1.5 对 1.4 毫秒），所以静止页面每秒约有 0.2 秒在绘制，此前约 0.03 秒；样本中超过 8 毫秒的帧由 12 增至 134。

Measured with `tool/measure_frame_cost.mjs` on two local release builds (0.5.1 and this version) in headless Chrome with GPU on one Windows desktop at 1440x1000, sampled in alternating batches of eight pages, one run. The headless browser presents about 144 frames a second, so the frame counts are not those of a 60 Hz display. Engine build and raster time, not frame delivery on a display, not another browser and not a phone.

- Before, every component page drew a frame for every display frame while nothing on it moved: the pulse of the sidebar NEW badges asked for one. With the pulse advancing in 50 ms steps ([DESIGN](DESIGN.md#behaviour-differences-400)), 55 of the 65 routes draw 20 frames a second while still (median 143 before). Home, Button, Switch and Skeleton still draw every display frame and Carousel, Countdown and CountUp more than 20: they show a looping or counting demo of their own.
- Median engine time over the 65 routes went from 359 ms to 48 ms for each second of a still page. The cost of one frame did not change: where the per-frame mean rose (Skill, Countdown), the cheap frames that only moved the badge are gone and the page's own frames remain.
- The blur strip above the chart type switcher: a build without it was 0.04 to 0.15 ms lower in raster time per frame on 12 chart routes (median 0.09 ms). At rest it changes 1,682 pixels by up to 9 of 255 over the page pattern, as the reference's strip does, so it stays.
- The chart routes are not dearer than other pages: in the same run a column chart page took 0.85 ms of raster time per frame, the Button page 0.97 ms and the Table page 1.23 ms. The rise from about 1.0 to 1.3 ms recorded at 0.5.0 was not seen again.
- Not done: the stepped pulse was not compared with the reference frame by frame, and was not looked at on a display; the step is pinned by a test only.

以 `tool/measure_frame_cost.mjs` 测量两个本地 release 构建（0.5.1 与本版本），无头 Chrome（启用 GPU）、一台 Windows 桌面机、1440x1000，每 8 页交替采样，仅一轮。无头浏览器每秒约呈现 144 帧，帧数不等同于 60 Hz 显示器。数值为引擎的构建与栅格时间，不代表显示器上的实际出帧，也不代表其他浏览器或手机。

- 此前每个组件页在静止时仍按显示器刷新率逐帧绘制，原因是侧栏 NEW 徽标的呼吸动画。改为每 50 毫秒一步后，65 个路由中 55 个在静止时每秒绘制 20 帧（此前中位数 143）。Home、Button、Switch、Skeleton 仍逐帧绘制，Carousel、Countdown、CountUp 高于 20 帧：它们自身带有循环或计数示例。
- 65 个路由静止一秒的引擎耗时中位数由 359 毫秒降至 48 毫秒。单帧开销未变：个别页面（Skill、Countdown）单帧均值上升，是因为只移动徽标的廉价帧消失，剩下的是页面自身的帧。
- 图表类型切换条上方的模糊条：去掉后 12 个图表路由每帧栅格时间低 0.04 至 0.15 毫秒（中位数 0.09）。静止时它在页面花纹上改变 1682 个像素（最多 9/255），与参考一致，故保留。
- 图表页并不比其他页面更贵：同一轮中柱状图页每帧栅格 0.85 毫秒，Button 页 0.97，Table 页 1.23。0.5.0 记录的约 1.0 升至 1.3 毫秒未再出现。
- 未做：分步呼吸未与参考逐帧比较，也未在显示器上查看；步进仅由测试保证。

## Frames during interaction at 0.5.3 / 交互中的帧开销（0.5.3，2026-12-26）

Measured with the scenarios of `tool/measure_frame_cost.mjs` on two local release builds (0.5.2 with the per-frame printout, and this version) in headless Chrome with GPU on one Windows desktop at 1440x1000, sampled in alternating batches of eight pages, one run per scenario. The pointer and the wheel are driven by the browser's debugging interface, not by a hand. "Build" is the engine's time for build, layout and paint of a frame, "raster" its time to draw it; both are engine timing, not frame delivery on a display, not another browser and not a phone. The headless browser presents about 144 frames a second, so "over 8 ms" counts frames that would miss a display of that rate.

| Scenario | Routes | Build, median of the routes' medians | Build, median of the routes' 95th percentiles | Frames over 8 ms, all routes |
|---|---|---|---|---|
| Scroll (wheel down, then up, 2 s) | 65 | 2.3 → 1.9 ms | 5.9 → 3.7 ms | 1853 → 905 |
| Hover (pointer crosses the content in rows, 2.4 s) | 65 | 1.2 → 1.3 ms | 3.2 → 2.8 ms | 1365 → 1134 |
| Entry (page opened again after its code is loaded, 1.5 s) | 64 | 2.9 → 2.9 ms | 7.8 → 6.4 ms | 1077 → 758 |
| Drawing a trend line on the candle chart (3 s) | 1 | 9.3 → 4.3 ms | 12.6 → 7.3 ms | 198 → 82 |
| Still | 65 | 1.0 → 1.1 ms | 1.5 → 1.7 ms | 65 → 34; frame rates unchanged |

- Pages that were dear: scrolling NoData took 11.9 ms of build time per frame at the median and now takes 1.9; Skill 17.9 → 7.0; Progress 13.6 → 7.1; Select 3.7 → 1.3. Opening them: NoData 12.0 → 2.6, Skill 18.1 → 6.5, Progress 14.0 → 5.0, Typewriter 6.8 → 2.1. On Skill and Progress more frames pass 8 ms than before although each is cheaper: the page now draws more frames in the same two seconds.
- The 20 chart routes while scrolling: median 4.8 → 4.0 ms, 95th percentile 12.2 → 7.9 ms, frames over 8 ms 1333 → 631. While the pointer crosses them the 95th percentile fell from 14.2 to 10.2 ms; the median did not fall (2.3 → 2.4 ms).
- Raster time did not change in any scenario (medians 1.4 to 1.9 ms).
- Appearance: 12 screenshots of the two builds (Button, Calendar, Card, NoData, Progress at rest and scrolled, Skill at rest and scrolled, Tag, Upload, column and candle chart) are identical pixel for pixel.
- Still dear, not changed: a chart with axes paints its whole plot (grid, axis text, marks) on every frame of a reading's 200 ms emphasis, about 4 to 6 ms each, and the candle page stays the dearest (hover 6.1 ms at the median, 18.1 ms at the 95th percentile); a component page is one layer, so a change anywhere in it, or a scroll, paints the whole page again; hovering the wallpaper swatches of the Background page takes a new snapshot (95th percentile 22 ms).
- Not done: no display, no other browser, no phone, one run per scenario; the scenarios do not open overlays (Select, DatePicker, Modal, Drawer), type, or drag anything but the trend line, and the gauge and arc readings were not stepped.

以 `tool/measure_frame_cost.mjs` 的场景模式测量两个本地 release 构建（带逐帧输出的 0.5.2 与本版本），无头 Chrome（启用 GPU）、一台 Windows 桌面机、1440x1000，每 8 页交替采样，每个场景一轮。指针与滚轮由浏览器调试接口驱动，不是人手操作。“构建”是引擎完成一帧的构建、布局与绘制记录的时间，“栅格”是把它画出来的时间；两者都是引擎计时，不代表显示器上的实际出帧，也不代表其他浏览器或手机。无头浏览器每秒约呈现 144 帧，“超过 8 毫秒”指在该刷新率下会掉的帧。

| 场景 | 路由数 | 构建：各路由中位数的中位数 | 构建：各路由 95 分位的中位数 | 超过 8 毫秒的帧（全部路由） |
|---|---|---|---|---|
| 滚动（滚轮向下再向上，2 秒） | 65 | 2.3 → 1.9 毫秒 | 5.9 → 3.7 毫秒 | 1853 → 905 |
| 悬停（指针逐行扫过内容，2.4 秒） | 65 | 1.2 → 1.3 毫秒 | 3.2 → 2.8 毫秒 | 1365 → 1134 |
| 入场（代码已加载后再次打开页面，1.5 秒） | 64 | 2.9 → 2.9 毫秒 | 7.8 → 6.4 毫秒 | 1077 → 758 |
| 在 K 线图上画趋势线（3 秒） | 1 | 9.3 → 4.3 毫秒 | 12.6 → 7.3 毫秒 | 198 → 82 |
| 静止 | 65 | 1.0 → 1.1 毫秒 | 1.5 → 1.7 毫秒 | 65 → 34；帧率不变 |

- 原先较贵的页面：滚动 NoData 页每帧构建中位数由 11.9 降至 1.9 毫秒；Skill 17.9 → 7.0；Progress 13.6 → 7.1；Select 3.7 → 1.3。打开页面：NoData 12.0 → 2.6，Skill 18.1 → 6.5，Progress 14.0 → 5.0，Typewriter 6.8 → 2.1。Skill 与 Progress 超过 8 毫秒的帧数反而增多，是因为每帧更便宜后，同样两秒内绘制的帧更多。
- 20 个图表路由滚动时：中位数 4.8 → 4.0 毫秒，95 分位 12.2 → 7.9 毫秒，超过 8 毫秒的帧 1333 → 631。指针扫过图表时 95 分位由 14.2 降至 10.2 毫秒；中位数没有下降（2.3 → 2.4 毫秒）。
- 各场景的栅格时间没有变化（中位数 1.4 至 1.9 毫秒）。
- 外观：两个构建的 12 张截图（Button、Calendar、Card、NoData、Progress 静止与滚动后、Skill 静止与滚动后、Tag、Upload、柱状图、K 线图）逐像素一致。
- 仍然较贵、未改动：带坐标轴的图表在一次读数的 200 毫秒强调动画中，每帧重画整个绘图区（网格、坐标轴文字、图形），每帧约 4 至 6 毫秒，K 线页仍最贵（悬停中位数 6.1 毫秒，95 分位 18.1 毫秒）；组件页是一个绘制层，页内任何变化或滚动都会重新绘制整页；在 Background 页悬停壁纸色块会重新生成快照（95 分位 22 毫秒）。
- 未做：未在显示器、其他浏览器或手机上测量，每个场景仅一轮；场景不包含打开弹层（Select、DatePicker、Modal、Drawer）、输入文字，或除趋势线外的拖动，也没有步进仪表盘与环形进度的读数。

## WebAssembly build measured, not adopted at 0.5.4 / 测量 WebAssembly 构建，未采用（0.5.4，2026-12-27）

The Gallery was built twice from the 0.5.3 sources, `flutter build web --release` (dart2js, CanvasKit) and the same with `--wasm` (dart2wasm, skwasm; single-threaded, because GitHub Pages cannot send the headers threads need), and the two were compared with the scripts of the sections above: headless Chrome with GPU on one Windows desktop at 1440x1000, local static server with gzip. Flutter's loader runs the WebAssembly build only where the engine is Chromium and has WasmGC; Firefox and Safari would get the script build from the same directory. The condition for switching was set beforehand: first paint faster and frame cost not worse. It was not met, so the deployed Gallery still builds dart2js.

| First load, 10 Mbit/s and 40 ms, median of 3 | First frame, new profile | Bytes before it | First frame, reload in the same profile |
|---|---|---|---|
| dart2js | 4.41 s | 4.6 MB | 0.57 s |
| `--wasm`, index unchanged (the script build is preloaded and never run) | 5.13 s | 5.5 MB | 0.26 s |
| `--wasm`, index preloading the module instead of the script | 4.03 s | 4.2 MB | 0.27 s |

| Frames, dart2js → `--wasm`, one run | Routes | Build, median of the routes' medians | Raster, the same | Frames over 8 ms, all routes |
|---|---|---|---|---|
| Still | 65 | 1.2 → 0.4 ms | 1.4 → 1.4 ms | 67 → 37 |
| Scroll | 65 | 1.7 → 0.6 ms | 2.0 → 2.0 ms | 1521 → 199 |
| Hover | 65 | 1.3 → 0.4 ms | 1.6 → 1.7 ms | 1309 → 257 |
| Entry | 64 | 2.5 → 1.2 ms | 1.6 → 1.6 ms | 888 → 199 |
| Drawing a trend line | 1 | 5.1 → 1.5 ms | 2.3 → 2.5 ms | 81 → 3 |

- Faster: the first frame by 0.4 s with the preload corrected, a reload by 0.3 s, and build time on every route.
- Worse, frame cost: raster time rose on the pages that draw the most shapes. Median raster per frame: Background 2.0 → 5.5 ms scrolling, 3.0 → 6.4 hovering, 3.0 → 7.2 opening; Progress 1.6 → 3.7 scrolling with the 95th percentile 2.9 → 19.9 ms, 93 → 69 frames a second and 8 → 88 frames over 8 ms (two repeats: 95th percentile 6.2 → 20.4 and 6.3 → 19.3 ms, 62 → 55 and 61 → 49 frames a second); Cursor 2.6 → 5.5, Table 2.2 → 3.8 and Typewriter 2.5 → 4.1 hovering; NoData about 0.9 more in every scenario. Build and raster together rose by more than 0.3 ms at the median on 7 routes still, 5 scrolling, 5 hovering and 3 opening, and fell on 47 to 57. A profile of Progress scrolling shows skwasm spending 1.67 s of a 3 s sample replaying and flushing the page's drawing where CanvasKit spends 0.75 s; this is the renderer, not the page's own code.
- Worse, appearance: on the Button page the card heading sits one pixel lower under skwasm (rows 209 to 221) than under CanvasKit and in the reference capture (rows 208 to 220), and the code sample text differs as well. All 65 routes were captured with both builds under reduced motion and none is identical; 40 differ from that heading row on, 19 differ by at most 2 of 255 in a channel. Only the Button page was read row by row; Home, Image and Skill differ over large areas that were not analysed (they animate or load images).
- Loading: a directory prepared by `tool/prepare_gallery_web.py` from a `--wasm` build loaded the module, its support script and skwasm in Chrome, and the script build with CanvasKit when the browser was made to report another engine; the only failed requests were the two deliberately missing images.
- Kept from this round: `tool/prepare_gallery_web.py` names the files of either build by content. Not kept: `--wasm` in the workflow and the preload of the module in `example/web/index.html`; with the index as it is, a `--wasm` build downloads the script build without running it.
- To adopt it later: the dear pages need their still drawing kept as images (as the wallpaper patterns are), text positions have to be compared with the reference again on skwasm, and from then on two renderers have to agree with the reference instead of one.
- Not done: no display, no Edge, Firefox, Safari or phone, one run per scenario, the deployed site was not measured, overlays and typing were not exercised, and nothing was measured with threads.

用 0.5.3 的源码把 Gallery 构建两次：`flutter build web --release`（dart2js、CanvasKit）与加 `--wasm` 的同一命令（dart2wasm、skwasm；GitHub Pages 无法发送多线程所需的响应头，因此是单线程），并用上文各节的脚本对比：无头 Chrome（启用 GPU）、一台 Windows 桌面机、1440x1000、本地静态服务器（gzip）。Flutter 的加载器只在 Chromium 内核且支持 WasmGC 的浏览器上运行 WebAssembly 构建；Firefox 与 Safari 会从同一目录取脚本构建。切换条件事先定好：首屏更快且帧开销不变差。条件未满足，线上 Gallery 仍构建 dart2js。

| 首次加载，10 Mbit/s、40 毫秒，3 次取中位数 | 首帧（全新配置） | 首帧前字节 | 首帧（同一配置重新加载） |
|---|---|---|---|
| dart2js | 4.41 秒 | 4.6 MB | 0.57 秒 |
| `--wasm`，index 不变（脚本构建被预加载但不运行） | 5.13 秒 | 5.5 MB | 0.26 秒 |
| `--wasm`，index 改为预加载模块 | 4.03 秒 | 4.2 MB | 0.27 秒 |

| 帧开销，dart2js → `--wasm`，一轮 | 路由数 | 构建：各路由中位数的中位数 | 栅格：同上 | 超过 8 毫秒的帧（全部路由） |
|---|---|---|---|---|
| 静止 | 65 | 1.2 → 0.4 毫秒 | 1.4 → 1.4 毫秒 | 67 → 37 |
| 滚动 | 65 | 1.7 → 0.6 毫秒 | 2.0 → 2.0 毫秒 | 1521 → 199 |
| 悬停 | 65 | 1.3 → 0.4 毫秒 | 1.6 → 1.7 毫秒 | 1309 → 257 |
| 入场 | 64 | 2.5 → 1.2 毫秒 | 1.6 → 1.6 毫秒 | 888 → 199 |
| 画趋势线 | 1 | 5.1 → 1.5 毫秒 | 2.3 → 2.5 毫秒 | 81 → 3 |

- 更快：修正预加载后首帧快 0.4 秒，重新加载快 0.3 秒，所有路由的构建时间都下降。
- 变差（帧开销）：图形最多的页面栅格时间上升。每帧栅格中位数：Background 滚动 2.0 → 5.5 毫秒、悬停 3.0 → 6.4、入场 3.0 → 7.2；Progress 滚动 1.6 → 3.7，95 分位 2.9 → 19.9 毫秒，每秒 93 → 69 帧，超过 8 毫秒的帧 8 → 88（重复两次：95 分位 6.2 → 20.4 与 6.3 → 19.3 毫秒，每秒 62 → 55 与 61 → 49 帧）；悬停时 Cursor 2.6 → 5.5、Table 2.2 → 3.8、Typewriter 2.5 → 4.1；NoData 各场景约多 0.9。构建加栅格的中位数上升超过 0.3 毫秒的路由：静止 7 个、滚动 5 个、悬停 5 个、入场 3 个；下降的有 47 至 57 个。对 Progress 滚动的剖析显示，3 秒采样中 skwasm 用 1.67 秒重放并提交页面的绘制，CanvasKit 用 0.75 秒；这是渲染器的差别，不是页面自身的代码。
- 变差（外观）：Button 页的卡片标题在 skwasm 下低一个像素（第 209 至 221 行），CanvasKit 与参考截图在第 208 至 220 行；代码示例文字也有差异。两个构建在减少动效下各截取全部 65 个路由，没有一张完全相同；40 张从该标题行起有差异，19 张每通道最多相差 2（满值 255）。只有 Button 页逐行读过；Home、Image、Skill 有大面积差异（有动画或加载图片），未分析。
- 加载：`tool/prepare_gallery_web.py` 处理过的 `--wasm` 构建目录在 Chrome 中加载了模块、其支持脚本与 skwasm；让浏览器报告为其他内核时加载脚本构建与 CanvasKit；失败的请求只有两张故意缺失的图片。
- 本轮保留：`tool/prepare_gallery_web.py` 能按内容命名两种构建的文件。未保留：工作流中的 `--wasm` 与 `example/web/index.html` 对模块的预加载；按现在的 index，`--wasm` 构建会下载脚本构建而不运行它。
- 以后要采用：较贵页面的静止绘制需要像壁纸图案那样保存为图片，文字位置要在 skwasm 上重新与参考对照，此后需要两个渲染器都与参考一致，而不是一个。
- 未做：未在显示器、Edge、Firefox、Safari 或手机上测量，每个场景仅一轮，未测线上站点，未操作弹层与输入，未测多线程。

## WebAssembly build adopted, and checks on it, at 0.5.5 / 采用 WebAssembly 构建及其上的检查（0.5.5，2026-12-27）

The three things 0.5.4 listed as the price of adopting `--wasm` were done, and the comparison was repeated with the same scripts and conditions (headless Chrome with GPU, one Windows desktop, 1440 wide, local static server with gzip; 0.5.3 dart2js build against the new `--wasm` build, pages sampled in alternating batches). The deployed Gallery now builds `--wasm`.

**Appearance.** Two causes made skwasm draw text differently from CanvasKit although layout reported the same positions. A `StrutStyle` without a font family is measured by each renderer's own default (CanvasKit: Roboto with even leading; skwasm: Roboto with proportional leading), which moved lines by a pixel; every strut now names its family, the Gallery's with the line box the reference shows, and `test/strut_family_policy_test.dart` keeps it so. A child `TextSpan` of a variable font that only inherits its weight is drawn by skwasm from the default weight with synthetic bold; inline code and code-sample tokens now name their weight. Full-page captures of all routes (100 images at 1440x4000, scrolled parts included): CanvasKit before and after is identical except the pages below and the pages that never repeat (Home wallpaper, Image loading, Time clock, Title animation, an Avatar photo); skwasm against CanvasKit on the same build differs by more than 2/255 only in anti-aliasing of curves, circle strokes and dash ends (Background, Badge, Card, Chart candle, Countdown, CountUp, NoData, Pagination, Progress, Skill, Table, Upload; Input by at most 3/255) and on the same never-repeating pages. No text position differs.

**Frame cost.** A timing probe of single primitives showed skwasm raster about a fifth to a third dearer for most shapes and twice as dear for SVG scene drawings, against a build phase about half as long. Scene drawings (Background scenes, Progress scene fills), the Progress track dots and the Gallery's dashed panel outlines are now kept as images, drawn as before. This changed CanvasKit pixels on Background (204 pixels, at most 16/255, scene edges), Progress (156 pixels, at most 51/255, scene fills) and by at most 3/255 on Cursor, Select, Typewriter, Upload and Skill. Drawing all dashes of an outline as one path was faster still but changed curved dashes and the painter's analytic test, and was not kept.

| Scenario, 65 routes, one run | Build + raster, median of the routes' medians, dart2js → `--wasm` | Raster alone | Frames over 8 ms, all routes |
|---|---|---|---|
| Idle | 4.0 → 4.3 ms | 2.2 → 3.4 | 626 → 418 |
| Scrolling | 3.8 → 2.9 | 1.8 → 1.9 | 1540 → 711 |
| Hovering | 2.6 → 1.9 | 1.3 → 1.4 | 1076 → 481 |
| Opening a page | 4.2 → 2.7 | 1.4 → 1.4 | 1571 → 682 |
| Drawing a trend line (Chart candle) | 4.5 → 3.1 | 1.6 → 1.9 | 39 → 6 |

| First frame, 10 Mbit/s and 40 ms, median of 3 | dart2js | `--wasm` |
|---|---|---|
| New profile | 4.63 s | 4.09 s |
| Reload in the same profile | 0.81 s | 0.33 s |

- The two builds are comparable only within this run. Its counts of frames over 8 ms are several times those of the 0.5.4 run for the same 0.5.3 build (idle 626 against 67, opening 1571 against 888) and its idle raster median is higher (2.2 against 1.4 ms): the machine was busier, in a way the alternating batches spread over both builds. So the table shows which build costs less under the same load, not what a page costs on a quiet machine, and it does not show the 0.5.5 changes as an improvement over the 0.5.4 `--wasm` build.
- Not better: while a page is idle, raster is 1 to 3.7 ms dearer on about thirty pages (most on Icon, Card, Pagination, Scrollbar, NoData, Table), and the idle median over the routes is 0.3 ms higher; every route's median stays at or under 8 ms and fewer frames exceed 8 ms. The same page varied by up to 2 ms between runs (Card measured 4.5 → 1.8 ms in a shorter run), so single-page differences under that are not established.
- Edge 159 (Chromium, runs the WebAssembly build): all routes loaded with no script error and no failed request except the two deliberately missing images; its 100 captures are identical to Chrome's except on the never-repeating pages.
- Not run: Firefox and Safari are not installed on the test machine. Flutter's loader gives them the script build with CanvasKit, which was exercised only in Chrome made to report another engine.
- Dark theme. The reference has none and the Gallery shows only light, so this was a self-check, not a comparison: one instance of every public component and its main states was rendered under `IslandTheme.create(brightness: Brightness.dark)` and looked at. Fixed: Upload icons took the dark page ink on the fixed light upload surfaces (1.1:1) and now use the light ink. Found and not changed, each a design decision: `IslandDrawerHost` with `pushBackground` shows its default white backplane around a dark page (the caller can pass `backgroundColor`); a disabled text field keeps the light disabled fill and is the brightest field on a dark page; the active Skeleton sweep covers the gaps between bars; Select, the pickers and Pagination fields stay light beside dark text fields; chart map labels measure 2.3–2.6:1 on two regions; the caret on light surfaces inside a dark theme is pale; plain text placed on `IslandBackground` inherits the dark ink over a light pattern (the component does not restyle its child). Not looked at in dark: pressed states, most hovers and focus rings, the Image preview overlay, left and top Drawers, most icon glyphs.
- Motion. Frames of eight animations were captured on the reference and on the Gallery in headless Chrome with one clock stepped 5 ms a frame (differences over 5 ms, about 1 px or 2/255 are meaningful; one run a side). Duration and the values at 25/50/75% agree within that for Modal mask and panel scale (250 and 300 ms), Drawer panel and background sink in both directions (360 ms), Carousel slide offset (350 ms), Rate pop and splash timing, Switch thumb (250 ms), Collapse open and close (307 and 255 ms) and the Chart bar entrance (800 ms; the reference starts two frames later). Fixed: a Tab that lost selection kept a grey pill behind it for 250 ms (its shadow faded under a fill that had already gone); a Rate star waiting for its turn in a burst kept full size where the reference holds it at .55. Different by the readable-motion decision in `docs/DESIGN.md`: the Modal panel and Carousel slide do not fade, and Tabs and Rate colours change at once. Seen, not changed: early in the Rate splash the reference ring is hollow around the star where ours is filled. Not measured: other Drawer directions and chart types, Carousel dots, Collapse icon and text, reduced motion, latency and dropped frames on a display.

0.5.4 列出的三项采用条件已完成，并按相同脚本与条件重新比较（带 GPU 的无头 Chrome，一台 Windows 桌面机，1440 宽，带 gzip 的本地静态服务器；0.5.3 的 dart2js 构建对比新的 `--wasm` 构建，页面交替分批采样）。线上 Gallery 现在使用 `--wasm` 构建。

**外观。** 布局报告的位置相同，但两个原因使 skwasm 画出的文字与 CanvasKit 不同。未写字体族的 `StrutStyle` 由各渲染器自己的默认字体度量（CanvasKit：Roboto、行距上下平分；skwasm：Roboto、按比例分配），行会差一个像素；现在每个 strut 都写明字体族，Gallery 的 strut 直接给出参考中的行盒，并由 `test/strut_family_policy_test.dart` 保持。可变字体的子 `TextSpan` 若只继承字重，skwasm 会用默认字重加合成粗体来画；行内代码与代码示例的各段现在写明字重。全部路由的整页截图（100 张，1440x4000，含滚动后的部分）：CanvasKit 改动前后除下述页面与永不重复的页面（首页壁纸、Image 加载、Time 时钟、Title 动画、一张 Avatar 照片）外完全一致；同一构建下 skwasm 与 CanvasKit 超过 2/255 的差异只在曲线、圆形描边与虚线端点的抗锯齿（Background、Badge、Card、K 线图、Countdown、CountUp、NoData、Pagination、Progress、Skill、Table、Upload；Input 至多 3/255）以及同样的永不重复页面。没有文字位置差异。

**帧开销。** 单一图形的计时探针显示：skwasm 对多数图形的栅格贵约两到三成，对 SVG 场景图贵一倍，而构建阶段约为一半。场景图（Background 场景、Progress 场景填充）、Progress 轨道圆点与 Gallery 的虚线面板轮廓现在保存为图片，画法不变。这使 CanvasKit 的像素在 Background（204 个像素，至多 16/255，场景边缘）、Progress（156 个像素，至多 51/255，场景填充）有变化，在 Cursor、Select、Typewriter、Upload、Skill 至多 3/255。把一个轮廓的全部虚线合成一条路径更快，但会改变弯曲处的虚线并使画笔的解析测试失败，未采用。

| 场景，65 个路由，一轮 | 构建 + 栅格：各路由中位数的中位数，dart2js → `--wasm` | 仅栅格 | 超过 8 毫秒的帧（全部路由） |
|---|---|---|---|
| 静止 | 4.0 → 4.3 毫秒 | 2.2 → 3.4 | 626 → 418 |
| 滚动 | 3.8 → 2.9 | 1.8 → 1.9 | 1540 → 711 |
| 悬停 | 2.6 → 1.9 | 1.3 → 1.4 | 1076 → 481 |
| 打开页面 | 4.2 → 2.7 | 1.4 → 1.4 | 1571 → 682 |
| 画趋势线（K 线图） | 4.5 → 3.1 | 1.6 → 1.9 | 39 → 6 |

| 首帧，10 Mbit/s、40 毫秒，3 次取中位数 | dart2js | `--wasm` |
|---|---|---|
| 新配置文件 | 4.63 秒 | 4.09 秒 |
| 同一配置文件内重新加载 | 0.81 秒 | 0.33 秒 |

- 两个构建只能在这一轮内部比较。这一轮超过 8 毫秒的帧数是 0.5.4 那一轮中同一个 0.5.3 构建的数倍（静止 626 对 67，打开页面 1571 对 888），静止栅格中位数也更高（2.2 对 1.4 毫秒）：机器更忙，而交替分批采样把这种负载摊到了两个构建上。所以表格说明的是同样负载下哪个构建更省，而不是安静机器上一个页面的开销，也不能说明 0.5.5 的改动相对 0.5.4 的 `--wasm` 构建有改善。
- 没有变好：页面静止时约三十个页面的栅格贵 1 到 3.7 毫秒（Icon、Card、Pagination、Scrollbar、NoData、Table 最多），各路由静止中位数的中位数高 0.3 毫秒；每个路由的中位数仍不超过 8 毫秒，超过 8 毫秒的帧更少。同一页面在不同轮之间相差可达 2 毫秒（较短的一轮中 Card 为 4.5 → 1.8 毫秒），小于此的单页差异不成立。
- Edge 159（Chromium，运行 WebAssembly 构建）：全部路由加载且无脚本错误，除两张故意缺失的图片外无失败请求；100 张截图除永不重复的页面外与 Chrome 完全一致。
- 未运行：测试机没有安装 Firefox 与 Safari。Flutter 的加载器给它们脚本构建与 CanvasKit，这条路径只在让 Chrome 报告为其他内核时走过。
- 深色主题。参考没有深色主题，Gallery 只展示浅色，所以这是自查而不是对照：在 `IslandTheme.create(brightness: Brightness.dark)` 下把每个公共组件及其主要状态各渲染一份并查看。已修：Upload 图标在固定浅色的上传表面上取了深色页面的墨色（1.1:1），现改用浅色墨色。发现但未改（均属设计决定）：带 `pushBackground` 的 `IslandDrawerHost` 在深色页面四周露出默认的白色底板（调用方可传 `backgroundColor`）；禁用的输入框保留浅色禁用底色，在深色页面上最亮；激活的 Skeleton 扫光覆盖条块之间的空隙；Select、选择器与 Pagination 的输入框在深色输入框旁保持浅色；图表地图标签在两个区域上为 2.3–2.6:1；深色主题中浅色表面上的光标偏淡；放在 `IslandBackground` 上的纯文字在浅色图案上继承深色墨色（组件不改写子组件样式）。深色下未查看：按下状态、多数悬停与焦点环、Image 预览遮罩、左侧与顶部 Drawer、多数图标。
- 动效。在无头 Chrome 中以统一时钟每帧步进 5 毫秒，对参考与 Gallery 各截取八个动画的帧（超过 5 毫秒、约 1 像素或 2/255 的差异才有意义；每边一轮）。时长与 25/50/75% 处的数值在此精度内一致：Modal 遮罩与面板缩放（250、300 毫秒）、Drawer 面板与背景下沉的两个方向（360 毫秒）、Carousel 滑动位移（350 毫秒）、Rate 弹跳与水花的时间、Switch 滑块（250 毫秒）、Collapse 展开与收起（307、255 毫秒）、柱状图入场（800 毫秒；参考晚两帧开始）。已修：失去选中的 Tab 身后会留下一块灰色胶囊 250 毫秒（阴影在已消失的填充下淡出）；一次点亮多颗星时，等待中的星保持原大小，而参考让它停在 .55。按 `docs/DESIGN.md` 的可读动效决定而不同：Modal 面板与 Carousel 幻灯片不淡入淡出，Tabs 与 Rate 的颜色即时切换。看到但未改：Rate 水花初期参考是围绕星星的空心环，我们是实心。未测量：Drawer 其他方向与其他图表类型、Carousel 圆点、Collapse 图标与文字、减弱动效、显示器上的延迟与掉帧。

## Phone browser, emulated, at 0.5.6 / 手机浏览器（模拟，0.5.6，2026-12-27）

Scope: the Gallery in a phone browser, not a native app. Everything here is desktop headless Chrome emulating a phone (375x812 at device pixel ratio 2, touch input, an Android Chrome user agent), with the reference in the same emulation. It is not a phone: real fonts, browser bars, the on-screen keyboard, safe areas, finger contact area and scroll momentum were not observed.

- Layout. Every route was captured whole on both sides at 375 wide; the captures were looked at except the parts named at the end of this item; ten routes also at 360 and 414. No page looked at is broken: no overflow stripes, no sideways page scroll, and the top bar, menu drawer and back arrow work as the reference. Fixed: a range DatePicker in a field too narrow for two dates cut both to `2026-08-…`; a date now shrinks to fit. Different, not changed: at 360 the Calendar header takes two rows where the reference still fits one by wrapping the month (the rule in `docs/DESIGN.md` wraps only below the minimum widths; the two sides place that limit a few pixels apart); Icon page code names are about a tenth wider (packaged monospace face against the browser's) and two are clipped; Rate with ten stars scrolls inside its card where the reference overflows it; Pagination and Table drop the next arrow to a second row where the reference overflows; the sticky chart-type switcher is 7px taller; the closable Tag row wraps one tag earlier. Not looked at: Icon list after 24 screens, and the tail (code samples and API tables) of Calendar and most chart pages.
- Touch. Performed on both sides with touch events and found alike: menu, Select (plain and searchable), DatePicker, TimePicker, Modal, Drawer in four directions, Notification, Image and Upload preview, text entry into Input, Form and searchable Select (a text element takes focus and typed text arrives, Chinese included), Switch, Checkbox, Radio, Rate, Tabs, Collapse, Pagination, Calendar day, chart readouts on line, bar and candle, two-tap trend line on the candle chart, sticky switcher. Fixed: a hover Tooltip did not open on touch at all; a touch tap on its trigger now opens it and the next touch elsewhere closes it, as a browser's sticky hover does, and the trigger still receives the tap. A touch that moves (a page swipe starting on the trigger) does not open it; that part was found by code review and is covered by a test, not by the emulated session. Different, not changed: with a Select or DatePicker panel open, a swipe that starts on the panel does not scroll the page and one that starts outside closes the panel (the reference scrolls and keeps it open); a tap a few pixels outside a small Switch or Radio misses, where the browser's touch adjustment lets the reference take it; a swipe over a bar chart leaves a readout open; a tall Upload picture-card thumbnail is letterboxed. Inconclusive: a fast swipe on Home stopped without momentum in three of four synthetic runs.
- Cost, WebAssembly build, phone viewport, main thread slowed four times, one run: first frame 5.2 s on a first visit and 1.7 s on a return visit at 10 Mbit/s (4.1 s and 0.35 s without the slowdown); 23.5 s on a first visit at 1.6 Mbit/s and 150 ms, where the 4.2 MB before the first frame is the whole of it. Idle, only 21 of 65 routes draw frames at all (the sidebar and its pulsing badge are off screen); their median frame is 11.3 ms, Skill and Progress above 16.7 ms. Scrolling, the median over the routes is 8.5 ms (build 2.6, raster 5.5), 34 routes are above 8 ms and Progress above 16.7 ms. Without the slowdown no route is above 16.7 ms idle. `tool/measure_frame_cost.mjs` and `tool/measure_first_paint.mjs` take `CPU` and `PHONE` for this.
- To look at on a real phone (the live Gallery): Home (swipe momentum), Tooltip (tap a hover example, then tap elsewhere), Input and Form (does the keyboard cover the field), Select and DatePicker (open, then swipe the page), Progress and Skill (does scrolling stutter), Chart candle (two taps draw a line; a swipe scrolls), Switch and Radio small sizes (are they easy to hit).

范围：手机浏览器中的 Gallery，不含原生应用。以下全部是桌面无头 Chrome 模拟手机（375x812、设备像素比 2、触摸输入、Android Chrome 的 UA），参考站点用同样的模拟。这不是真机：真实字体、浏览器工具栏、软键盘、安全区、手指接触面积与滚动惯性均未观察。

- 布局。375 宽下两边每个路由整页截图；除本条末尾列出的部分外都已查看；另有十个路由在 360 与 414 下查看。查看过的页面没有坏页：没有溢出条纹，没有页面横向滚动，顶栏、菜单抽屉与返回箭头与参考一致。已修：范围 DatePicker 在放不下两个日期的窄输入框里把两个日期都截成 `2026-08-…`；现在日期缩小以放下。不同但未改：360 宽时 Calendar 头部占两行，参考靠把月份换行仍放在一行（`docs/DESIGN.md` 的规则只在低于最小宽度时换行，两边对这个界限相差几个像素）；Icon 页的代码名宽约一成（内置等宽字体对比浏览器字体），有两个被裁；十颗星的 Rate 在卡片内横向滚动，参考溢出卡片；Pagination 与 Table 把"下一页"箭头换到第二行，参考溢出；吸顶的图表类型切换条高 7px；可关闭的 Tag 行早一个换行。未查看：Icon 列表 24 屏之后的部分，以及 Calendar 与多数图表页尾部（代码示例与 API 表）。
- 触摸。两边用触摸事件实际操作且结果一致的：菜单、Select（普通与可搜索）、DatePicker、TimePicker、Modal、四个方向的 Drawer、Notification、Image 与 Upload 预览、Input/Form/可搜索 Select 的文字输入（文本元素获得焦点，输入的文字含中文到达）、Switch、Checkbox、Radio、Rate、Tabs、Collapse、Pagination、Calendar 日期、折线/柱状/K 线的读数、K 线图两次点按画趋势线、吸顶切换条。已修：悬停触发的 Tooltip 在触摸下完全打不开；现在触摸触发元素会打开它，下一次触摸别处关闭它，与浏览器的"粘滞悬停"一致，触发元素仍然收到这次触摸。滑动（从触发元素开始滑动页面）不会打开它；这一点由代码审查发现并由测试覆盖，模拟会话中没有操作过。不同但未改：Select 或 DatePicker 面板打开时，从面板上开始的滑动不滚动页面，从面板外开始的滑动会关闭面板（参考会滚动并保持打开）；点在小号 Switch 或 Radio 外几个像素处不会命中，参考靠浏览器的触摸修正能命中；在柱状图上滑动会留下一个读数；较高的 Upload 图片卡片缩略图上下留边。未定：首页上的快速滑动在四次合成操作中有三次没有惯性。
- 开销，WebAssembly 构建、手机视口、主线程降速四倍、一轮：10 Mbit/s 下首次访问首帧 5.2 秒、再次访问 1.7 秒（不降速为 4.1 秒与 0.35 秒）；1.6 Mbit/s、150 毫秒下首次访问 23.5 秒，几乎全部花在首帧前的 4.2 MB 上。静止时 65 个路由中只有 21 个会出帧（侧栏及其脉动徽标不在屏幕上）；它们的帧中位数为 11.3 毫秒，Skill 与 Progress 超过 16.7 毫秒。滚动时各路由中位数为 8.5 毫秒（构建 2.6、栅格 5.5），34 个路由超过 8 毫秒，Progress 超过 16.7 毫秒。不降速时静止没有路由超过 16.7 毫秒。`tool/measure_frame_cost.mjs` 与 `tool/measure_first_paint.mjs` 用 `CPU` 与 `PHONE` 做这项测量。
- 需要在真机上看的（线上 Gallery）：首页（滑动惯性）、Tooltip（点一个悬停示例，再点别处）、Input 与 Form（键盘是否挡住输入框）、Select 与 DatePicker（打开后滑动页面）、Progress 与 Skill（滚动是否卡顿）、K 线图（两次点按画线，滑动滚动页面）、小号 Switch 与 Radio（是否容易点中）。

## Close-out of 0.5.1 to 0.5.6, at 0.5.7 / 0.5.1–0.5.6 收尾（0.5.7，2026-12-27）

A summary; the sections above hold the numbers and conditions. Nothing here is a claim of visual parity or of readiness for commercial use.

| Release | What changed | Evidence | Limit |
|---|---|---|---|
| 0.5.1 | Measured offsets against the reference followed up; chart volume bars at 3:1 | Geometry and contrast tests | Component text 1–3 px offsets on several pages remain, listed in that section |
| 0.5.2 | Idle frames: the sidebar badge pulse steps instead of animating every frame | Alternating frame sampling of two builds | Pages with their own running demos still tick |
| 0.5.3 | Frame cost while opening, scrolling, hovering and drawing | Scenario sampling on 65 routes | One desktop machine, headless Chrome |
| 0.5.4 | WebAssembly build measured, not adopted | First paint and frame cost of both builds | — |
| 0.5.5 | Renderer differences fixed, WebAssembly build adopted; Edge, motion frames and a dark-theme self-check | Pixel comparison of both renderers from one build; stepped-clock frame capture; all routes in Edge 159 | The frame-cost comparison is one run on a busy machine; idle raster is dearer on about thirty pages; the dark theme has no reference to compare with |
| 0.5.6 | Phone browser in emulation; touch tooltip, narrow range field, scene clip | Emulated captures and touch sessions on both sides; tests | No device was used |

An independent read-only review of the whole range (one reviewer, by reading, nothing run) reported thirteen findings. Fixed in 0.5.6: a tooltip opening on a touch that scrolls; an enlarged scene drawn outside its box until it was still; the track dots kept twice; unreachable branches in the web preparation tool; three statements in this file that contradicted the code or each other; a missing caveat on the 0.5.5 frame-cost run; an overstated test claim in `docs/MAINTENANCE.md`; two unregistered behaviour differences. Recorded, not changed: kept images are enlarged bitmaps under an ancestor that magnifies them; a range date shrinks without a lower limit (awaits a decision, `docs/DESIGN.md`); the Gallery's dashed panel images have no size cap; a browser without WebGL downloads the unused module before running the script build; the Gallery's inline code spans name their weight by hand, without a test. The reviewer did not check runtime behaviour, the measurements, most chart code outside the changes, or the agreement of the Chinese and English text.

Decided by the owner on 2026-12-27 and applied at 0.5.8: the range date keeps shrinking; the Rate splash is a ring as in the reference; in a dark theme the disabled text field and the DrawerHost backplane go dark while Select, picker and Pagination fields and the chart map labels stay as they are; the page scrolls under an open panel on touch as in the reference; the sidebar NEW badge has the reference white text and pulses every frame again (the 50 ms steps of 0.5.2 made its text jump in size, so the idle-frame saving recorded in the 0.5.2 section no longer holds for pages that show the sidebar; not re-measured). The touch behaviour of 0.5.8 is covered by tests and was not repeated in an emulated session. Still awaiting the owner: extra touch slop on small controls; a look at the listed pages on a real phone.

中文摘要：上表按版本列出改了什么、证据是什么、边界在哪里；数字与条件见各节。一次独立只读审查（一位审查者，只读代码，未运行）报告十三条发现：已在 0.5.6 修正的有触摸滑动误开提示、放大的场景在静止前画出盒外、轨道圆点被缓存两次、网页准备工具中走不到的分支、本文件中三处与代码或彼此矛盾的说法、0.5.5 帧开销那一轮缺少的限定说明、维护文档中夸大的测试说法、两处未登记的行为差异。已记录未改的有：缓存成图的内容被祖先放大时是放大的位图；范围日期缩小没有下限（待决定，见 `docs/DESIGN.md`）；Gallery 虚线面板的图没有尺寸上限；没有 WebGL 的浏览器会先下载用不到的模块；Gallery 行内代码的字重靠手写保持，没有测试。审查者没有检查运行时行为、测量数字、改动之外的大部分图表代码以及中英文是否逐句一致。所有者已于 2026-12-27 决定并在 0.5.8 落实：范围日期保留缩小；Rate 水花改为与参考一致的空心环；深色主题下禁用输入框与抽屉底板改深色，下拉、选择器、分页的输入框和地图标签保持不变；触摸时面板下的页面可以滚动，与参考一致；侧栏 NEW 徽章改回参考的白字，并恢复每帧呼吸（0.5.2 的 50 毫秒一步会让文字大小跳变，因此 0.5.2 一节记录的静止帧节省对显示侧栏的页面不再成立；未重新测量）。0.5.8 的触摸行为由测试覆盖，没有在模拟会话中重做。仍待所有者决定：小控件的额外触摸容差、在真机上看一遍列出的页面。这里的任何内容都不是视觉一致或可商用的声明。

## Not yet verified / 尚未验证

| Area | Boundary / 边界 |
|---|---|
| Browser hover | Qualified intermediate raw frames in Chrome and Edge are incomplete. / Chrome、Edge 悬停中间原始帧证据不完整。 |
| Firefox, Safari | Not installed on the test machine; the script build with CanvasKit that they would run was exercised only in Chrome reporting another engine (0.5.5). / 测试机未安装；它们会运行的脚本构建与 CanvasKit 只在让 Chrome 报告为其他内核时走过。 |
| Phone | No device was used; a phone browser was checked only in desktop Chrome emulation (0.5.6). Native Android and iOS builds were not run. / 没有用真机；手机浏览器只在桌面 Chrome 模拟中检查过。原生 Android、iOS 构建未运行。 |
| Dark theme | The reference has none, so it was a self-check of each component, not a comparison; the items awaiting a decision are in the 0.5.5 section. / 参考没有深色主题，所以是逐组件自查而不是对照；待决定事项见 0.5.5 一节。 |
| Edge narrow viewport | The required actual 375px after-state capture remains outstanding. / 仍缺实际 375px 的修复后画面。 |
| Native presentation | Rendered application pixels do not establish OS outer-window or physical-panel presentation. / 应用像素不证明系统外窗或物理屏幕呈现。 |
| Packaged onsite use | Fresh package hashes and builds do not replace a new mouse/keyboard/hover/performance run of those binaries. / 新包校验与构建不能替代对应二进制现场复测。 |
| Notification/Tooltip motion | Entry/exit translation rounds to whole device pixels (2026-11-13). The unchanged 0.25 oracle passes in the Flutter test host for all 42 cases (pixel ratios 1 and 1.25, three sample times) and on the Windows engine for the 20 cases its native entry registers (pixel ratio 1, one 16ms sample). Native pixel ratio 1.25 and the remaining sample times were not run on the engine; the earlier 18 failed measurements remain historical evidence. / 位移按整设备像素取整。测试宿主下 42 项（像素比 1、1.25，三个采样时刻）在原 0.25 阈值内全部通过；Windows 引擎下原生入口登记的 20 项（像素比 1，16ms 单次采样）全部通过。引擎上未跑像素比 1.25 与其余采样时刻；此前 18 项失败保留为历史证据。 |
| Full performance | No quiet-load, all-component, all-state, all-platform 60fps certification. / 未证明低负载及全组件、全状态、全平台 60fps。 |
| Icon paint (709 glyphs of the 1.14.0 step; the 228 added by 1.17.0 and the 9 added and 45 redrawn by 1.18.0 are measured only, with 42 roles and `rope`, and two roles of 1.18.0, kept by owner decision) | The outcomes of the 2026-11-17 and 2026-11-18 icon rules are measured and were accepted by the owner as a set on 2026-11-19, not glyph by glyph, including role-carried decisions on redrawn geometry such as the owl and penguin eyes ([DESIGN](DESIGN.md#owner-decisions-2026-11-18)). No role is held: the five red negation slashes are `#E46C4F`, which still measures 1.66:1 on the light canvas, and 15 roles keep upstream paint by owner decision ([DESIGN](DESIGN.md#owner-decisions-2026-11-18)). / 图标配色结果仅为实测，未做目视审查；重绘几何上沿用的角色决定（如猫头鹰、企鹅的眼睛）待所有者确认。没有搁置角色：五条红色否定斜线为 `#E46C4F`，在浅色画布上仍仅 1.66:1；15 项角色按所有者决定保留上游配色。 |

Screen-reader execution is outside the completed scope; excluded does not mean tested or certified. Semantic contracts and keyboard tests remain maintained. Native mobile platforms need separate validation; a phone browser was checked in desktop emulation only (0.5.6 section), not on a device.

读屏器运行不在已执行范围内，排除不等于通过或认证；语义契约及键盘测试继续维护。原生移动平台需要独立验证；手机浏览器只在桌面模拟中检查过（见 0.5.6 一节），没有在真机上检查。

## Verification method / 验证方法

Compare the same route, viewport, DPR, fonts, theme, input state and animation phase. Check entry, exit, reversal, rapid reopening, cancellation, disposal and reduced motion. Validate actual composited colors, including alpha, images, gradients and nested controls, against the design budgets. Preserve callback rejection, borrowed-resource ownership and explicit child styling.

对齐路由、视口、DPR、字体、主题、输入状态及动画阶段；覆盖进入、退出、反向、快速重开、取消、卸载和减少动态效果。按设计预算检查 alpha、图片、渐变及嵌套控件的实际合成色，并保留回调拒绝、借用资源所有权和显式子样式。

Commands and test ownership are documented in [MAINTENANCE](MAINTENANCE.md). Raw logs, source-bound measurements and private review records are stored outside the public product repository; this page publishes the user-relevant boundary without embedding workstation paths or session history. Source changes require fresh evidence for the changed scope.

命令和测试职责见[维护说明](MAINTENANCE.md)。原始日志、源绑定测量和私有审查记录保存在公开产品仓库之外；本页公开使用边界，不嵌入本机路径或会话历史。源码变更后必须按受影响范围重新验证。

## Web first paint (2026-12-24)

Measured with `tool/measure_first_paint.mjs`: local release builds served with gzip, headless Chrome with GPU on one Windows desktop, a fresh profile per cold load, median of 3. This is not the deployed site, another browser or a mobile device.

| Build | Network | Cold first contentful paint | Cold first frame | Bytes before first frame | Warm first frame |
|---|---|---|---|---|---|
| main before this change (dart2js, CanvasKit) | 10 Mbit/s, 40 ms | none before the frame | 10.8 s | 8.0 MB (fonts 4.7) | 2.7 s |
| two font layers, placeholder, preloads | 10 Mbit/s, 40 ms | 0.5 s | 7.6 s | 4.6 MB (fonts 1.3) | 2.7 s |
| same, one run | unlimited | 0.3 s | 0.7 s | 4.6 MB | 0.5 s |
| same sources, `--wasm` (skwasm) | 10 Mbit/s, 40 ms | 0.3 s | 4.9 s | 5.4 MB (fonts 1.3) | not read |
| same, one run | unlimited | not read | 0.4 s | 5.4 MB | 0.24 s |

Deployed site after the change (GitHub Pages, same script and desktop, median of 3). The deployed site was not measured before the change, so there is no deployed before figure, and these rows are not comparable with the local rows above: the server, transport and compression differ.

| Network | Cold first contentful paint | Cold first frame | Bytes before first frame | Warm first frame |
|---|---|---|---|---|
| 10 Mbit/s, 40 ms | 0.6 s | 4.9 s | 4.6 MB (fonts 1.3), none to other origins | 1.0 s |
| unlimited | 0.8 s | 1.8 s | 4.6 MB | 1.0 s |

- The network limit also delays requests answered from the cache; the warm figure under the limit is not a cache measurement.
- `--wasm` was an experiment here. It was measured in full at 0.5.4 and not adopted then; it was adopted at 0.5.5 (sections above), and the deployed Gallery builds `--wasm` since.
- Deferred story parts were not built: the Gallery's own code is 0.24 MB and the library 0.41 MB of the 4.3 MB script (`--dump-info`); the rest is the framework and the Dart runtime.

## Web frame cost at 0.5.0 (2026-12-24)

Measured with `tool/measure_frame_cost.mjs`: two local release builds (main before the 4.1.1 work, and this version), each with the frame-timing define, in headless Chrome with GPU on one Windows desktop at 1440x1000. Every route is opened, left for 2.5 s and sampled idle for 3 s; the two builds are sampled in alternating batches of eight pages. One run, engine build and raster time per frame, not frame delivery on a display, not another browser and not a phone.

| Build | Median build + raster over 65 routes | Worst route |
|---|---|---|
| main before this version | 2.47 ms | 6.39 ms |
| 0.5.0 | 2.57 ms | 4.99 ms |

- The merged Chart page and its type links: raster time went from about 1.0 ms to about 1.3 ms per frame (the type switcher's backdrop strip is always on); the candle type from 1.01 ms to 1.69 ms with all tools open. Build time did not rise.
- Not covered: the cost while a chart's entry animation runs, while a trend line is being drawn, and while the page scrolls under the sticky switcher.
