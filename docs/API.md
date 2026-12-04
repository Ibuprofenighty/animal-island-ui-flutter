# Public API / 公共接口

## Implemented reference stories / 已有参考展示

The registry in `example/lib/pages/stories/registry.dart` owns executable page presence. Run `tool/reference_coverage.py` to compare against all 44 components and the guide. Presence does not mean complete visual/state coverage.

- Button / IconButton: typed variants and sizes, disabled/loading behavior, explicit content slots; ActionSurface owns activation.
- Title: layer/ribbon/tab silhouettes and reference palettes; inherited nowrap defaults and a horizontally intrinsic surface that may overflow the host layout slot.
- Icon: 709 pinned Naive Icons names (v1.14.0); currentColor strokes inherit IconTheme unless color is explicit; internal multicolor paint remains asset-owned. Paint roles follow the importer rules ([MAINTENANCE](MAINTENANCE.md)); no role is held. The five red negation slashes are deepened to `#E46C4F` (rule O6), and 15 roles keep upstream paint by owner decision (rule O7, `import_v1_14.settled` in `docs/icon-paint-roles.json`), which a contrast matrix does not certify. The glyph outcomes are measured and were accepted by the owner as a set on 2026-11-19, not glyph by glyph.
- Tag: four variants, palette, sizes, closable/clickable states; close does not activate the wrapper.
- Divider: reference line variants (including the animated `oceanWave`) or repeated icon slot.
- Input / Switch / Checkbox / Radio: editing and controlled selection; stable option values.
- Select: typed options, controlled value or `IslandSelect.uncontrolled(initialValue:)`, search/filter/clear; yellow panel opening below the trigger by default (`variant: normal`) or beside it (`game`), keyboard and outside dismissal.
- TimePicker: controlled nullable value or explicit uncontrolled constructor; pending preview, confirmation, step values, controlled open state.
- Rate: controlled/uncontrolled value, preview, keyboard, clear/read-only.
- Modal: reference game/normal surfaces and route-based dismissal.
- Skeleton: paragraph rows share one full-block sweep, which pauses while the placeholder is scrolled out of view. A short rowWidths list repeats its last fraction; an empty list uses full width. Loading=false preserves the caller child; absent child retains the placeholder.
- Typewriter / CodeBlock: placeholders and reduced motion; grapheme-safe explicit rich text; syntax display and clipboard lifecycle.
- Time / Countdown: instance-owned timers, injectable clock, deadline-based remaining time, one completion per deadline. Time has a clock-card and a game HUD variant with token-formatted weekday/date; Countdown has optional colour reminders and a final-seconds shake.
- Background: 19 reference wallpapers; only paints behind content. Scene assets shared with Progress.
- Footer: current or supplied year and copyright content.
- Scrollbar: a vertical, horizontal or two-axis scroll area with the island thumb; optional track, thumb colour and thickness; content padding; borrowed controllers.
- Progress: clamped percent, three sizes, optional scene or solid `color`, optional ocean `wave`, custom visual/semantic values; parent owns business progress.
- Avatar / AvatarGroup: explicit image/icon/content slots, load failure policy, inherited group defaults and opaque child overlap layout.
- Badge: mutually exclusive numeric/text/custom indicator slots, overflow/zero/dot states and optional wrapped child.
- Calendar: an always-visible month panel with controlled or component-owned selection and month, event bars and optional drag-to-create.
- NoData: static empty-content artwork, title, description and action slots in three variants and sizes.
- Chart: 19 chart kinds from typed data constructors with a shared legend, tooltip, keyboard reading and data table.

- Collapse: controlled/uncontrolled disclosure, opaque persistent slots, hidden focus exclusion and header focus restoration.
- Card: normal/dashed surface, 13 colorways and optional matching dot patterns; hover is independent of activation.
- Loading: full viewport snow or circle reveal (`type`), delay, decorative exit/reentry and local ticker; host owns business activity.
- Tabs: stable value-keyed items and focus, controlled/uncontrolled selection, active-panel lifecycle and keyboard traversal. The draft labels/index API is removed; the reference leafAnimation no-op is not reintroduced.
- BackTop: borrowed explicit/primary scroll controller, strict visibility threshold, keyboard return and independent viewport semantics.

Only the current reference component families and their explicit support types are exported. Export presence does not establish full page/state acceptance.

## Ownership / 所有权

A controlled callback proposes state; it does not commit it. Use stable value identities across reorder/removal. Borrowed TextEditingController and FocusNode instances are not disposed by components. Slot widgets retain their styles, keys and actions. Groups use inherited defaults, never runtime-type inspection or child reconstruction.

Title owns the intrinsic horizontal size of its painted surface and supplies non-wrapping, visible-overflow text defaults for every variant. The host retains control of placement and occupied layout constraints; the surface can extend beyond that slot. Supply a finite width inside a constraint-dependent child when needed. Explicit child text/layout choices remain authoritative; Title never derives them by inspecting the child tree.

IslandTimePicker uses IslandTimeValue(hour, minute, second), independent of date/timezone. Its normal constructor requires value and onChanged; null is a real controlled empty value. The uncontrolled constructor uses initialValue. open is independently controlled when non-null. `format` uses the same core tokens as `IslandTimeValue.format`; an unescaped `ss` shows the seconds column.

IslandProgress uses percent in 0–100, not the superseded 0–1 draft API. IslandBadge uses count/text/indicator, not the former tone label. IslandAvatar uses child/icon/image and size/dimension, not initials. All local consumers are updated together.

## Slot layout constraints / 插槽布局约束

Slot widgets keep their styles and actions, but these components lay them out in a fixed way. Each statement is also in the component contract.

- **Select `notFound`:** with no visible option the panel is as wide as the `notFound` content plus 28 (14px each side), limited to the viewport width less 16, so a custom widget keeps its own width. With options the panel is the widest label plus 60, at least 80.
- **Form `IslandFormItem.child` / `IslandFormField.builder`:** fills the control column width in a row at least 32px high, vertically centred; the control's own width is overridden. Wrap it in `Align` to keep its own width.
- **Avatar `child` / `icon`:** centred in the fixed square, inset by `gap`, scaled down (never up) to fit, and clipped by the square.
- **Tooltip `content`:** the bubble is content-width up to 240 (normal) / 280 (island) including padding; wider content wraps. Content is measured with `IntrinsicWidth`, so a `LayoutBuilder` or other constraint-dependent widget needs a fixed width around it.
- **Notification `icon`:** centred in the 32px type disc and constrained to at most 32×32; icons default to size 18 and the type ink.
- **Upload `child`:** centred in the 84×84 add tile in picture-card mode; centred in a full-width zone with 30/22px inset in drag mode; otherwise it replaces the default button unchanged.
- **Drawer `child` / `footer`:** `child` sits at its own width at the top-left of the scrolling body, `footer` is aligned right. Both are physical left/right and do not follow RTL directionality.
- **Tag `child`:** unflexed with unbounded width, as the reference `white-space: nowrap`; long text neither wraps nor ellipsizes. Give it a finite width (for example a `SizedBox` around a single-line `Text` with ellipsis) to bound it.
- **Badge `indicator`:** centred in a pill of fixed height 20 (medium) / 16 (small) including its 2px border, so it is at most 16 / 12 high; the width follows the indicator plus 6 / 4px side padding.
- **Chart tooltip `builder`:** the panel is min(260, viewport width − 16) wide with 16/14px padding and builder content wider than that widens it up to min(400, viewport width − 16); the content is laid out between those widths less 32 and wraps beyond; taller content scrolls vertically. The default content keeps the 260 panel.

插槽组件保留自身样式与操作，但以下组件按固定方式布局插槽，每条也写在组件契约中：Select 无可见选项时面板宽度为 `notFound` 内容宽度加 28（受视口宽度减 16 限制），有选项时为最宽标签加 60、至少 80；Form 控件铺满控件列宽度（行高至少 32、垂直居中），用 `Align` 包裹可保留自身宽度；Avatar 的 `child`/`icon` 在固定方形内按 `gap` 内缩并只缩小不放大，超出部分被裁切；Tooltip 气泡随内容宽度、最大 240（普通）/280（island），内容以 `IntrinsicWidth` 测量，依赖约束的组件需外包固定宽度；Notification `icon` 居中于 32px 圆底内、最大 32×32，图标默认 18；Upload 图片卡片模式居中于 84×84，拖拽模式居中于铺满宽度的区域，其他模式直接替换默认按钮；Drawer 的 `child` 位于主体左上、`footer` 靠右，均为物理方向，不随 RTL 翻转；Tag `child` 不伸缩、宽度不受限，长文本不换行也不省略，需由调用方给出有限宽度；Badge `indicator` 居中于高 20/16（含 2px 边框）的胶囊内，最高 16/12；Chart 提示框宽 min(260, 视口宽度 − 16)，更宽的 `builder` 内容可把它撑宽到 min(400, 视口宽度 − 16)，内容在这两个宽度减 32 之间布局，超出则换行，更高的内容纵向滚动；默认内容保持 260。

## Evidence / 证据

Component contracts live under `components/`. Composition and lifecycle tests exercise rejection, nested actions, defaults, reorder and disposal. Gallery tests check real fonts and layout at registered widths. Exact visuals, all interaction states and release acceptance remain pending; screen-reader execution is excluded by the current user scope.

## Pagination and Table

Pagination uses one immutable `IslandPaginationValue(page, pageSize)`. The default constructor is controlled; `.uncontrolled` owns only its initial value. Total changes normalize the displayed value without emitting a user event. Size changes deliver one normalized value; a rejecting controlled parent remains authoritative.

Table requires stable row keys and typed columns containing opaque header/cell Widgets. Optional `IslandTablePagination` supplies the parent-owned client pagination configuration. Table slices data once and composes a controlled Pagination. Reordering preserves row identity, and cell actions must not invoke row actions. Neither component mutates caller collections or takes ownership of caller resources. Auto columns share the finite intrinsic widths of their mounted cells and reflow when a child changes its own content. Set `IslandTableColumn.width` for constraint-dependent widgets such as LayoutBuilder. Width includes cell padding; when all columns specify widths, extra available space is distributed proportionally. 单元格仍是不透明插槽；Table 只通过显式注册的渲染单元同步列约束，不重复挂载子组件。

When `rows` is empty the table always shows its 48px chart icon; `empty` replaces only the text beneath it (the localized "no data" when null), spans the cell width inside its padding and inherits centred 14px muted text and icon colour defaults, so an `IslandNoData` or other block fits there. 行为空时表格始终显示 48px 图表图标；`empty` 只替换其下方文字（为 null 时为本地化的“暂无数据”），横向铺满单元格内边距内的宽度，并继承居中的 14px 弱化文字与图标颜色，可放入 `IslandNoData` 等块级内容。

Table line-box minima scale with inherited text scaling. They do not cap row height: taller or multiline opaque content expands its row. 行框最小值随文字缩放变化，不截断更高的单元格内容。

Acceptance: controlled rejection, page-size clamping, total shrink, zero records, keyboard/outside dismissal, stable row reordering, child action isolation, two Gallery viewport sizes, and Windows/Web reference captures. Visual parity remains NOT_ACCEPTED until compared.

## CountUp

`IslandCountUp` owns its timeline, pause state, celebration and delayed repeats. The host owns target/start/counting intent. Callback replacement and formatting changes do not restart an animation. A borrowed `IslandCountUpController` offers reset; a reset during onUpdate supersedes the old completion. Builder/prefix/suffix are visual slots, excluded from focus and animated live announcements. Controls belong outside them. `semanticLabel` (`String?`, default null) explicitly names the value; the component never extracts a name from builder or affix widgets. CountUp and Countdown share only outer NumberSurface decoration and inner NumberPlate styling, not time state or callbacks.

## Carousel

`IslandCarousel<T>` uses stable `IslandSlide<T>.value` identities. Controlled proposals can be rejected. Inactive children retain state while being excluded from focus, hit testing and semantics; only the active child contributes height. Arrow/Home/End navigation belongs to the focused carousel region, so opaque child editors retain their keys. Autoplay pauses on region entry and resumes explicitly or after leaving; moving focus inside the region is not another entry. Primary region focus paints an external2px outline offset3px; descendant focus hands the indicator to its own control. Arrow/dot/rotation controls use external2px outlines offset2px with opaque white backing over unknown photos. These decorations reuse FocusOutline and do not add layout, focus nodes or slide lifecycles. Explicit photo captions remain caller-owned; their Gallery presentation and named contrast exception follow [DESIGN](DESIGN.md#home-host-and-photo-gradient). The runtime never extracts or restyles child content.

## Image

`IslandImage` accepts an ImageProvider. It owns preview visibility and removes only its own route on source replacement/disposal; it never pops an unrelated dialog. Preview dismissal restores the trigger only when its page is current. Lazy mode defers provider resolution until near the viewport. Load/error callbacks are source-bound; error frames are noninteractive. Card/Image share paper palette data; Avatar/Image share decode lifecycle handling.

### Tooltip
`IslandTooltip` observes hover and keyboard focus on a descendant (the `focus` trigger observes every focus and no hover); `.click` passes a toggle to an explicit trigger builder. The child owns its action, editing and focus. `message` supplies semantics; optional `content` is a noninteractive rich display slot. Twelve placements, normal/island surfaces, border toggles, 100 ms hover travel grace and 250 ms motion. Escape dismisses without stealing focus. No child cloning or pointer-event interception.

### Notifications
`IslandNotifications` borrows one `IslandNotificationsController`; its creator disposes it. `show(config, id:)` returns an identity-bound handle. `update` returns false from the instant dismissal starts, so stale progress cannot revive a notification or update a later generation with the same ID. The controller owns expiration and the 250 ms removal timer. `onDismiss` runs at the committed closing transition; `onClose` after removal. Body, action and close callbacks remain independent. Zero duration means persistent. A hovered notification, or one with keyboard focus, does not expire and leaving it restarts the full duration. Six groups render in ViewportOverlay; framework scopes are captured, arbitrary application dependencies must be passed as values.

### Drawer and Cursor
`IslandDrawerHost` explicitly owns a page background below the Navigator Overlay. Descendant controlled drawers register only their own open/depth state. Closing requests never commit open locally. Panel content remains mounted but hidden from pointers, focus and semantics when closed. Focus loops inside and returns after accepted close; the transparent Material viewport surface supports opaque native Flutter controls.

`IslandCursor` observes mouse motion and delegates cursor selection to Flutter MouseTracker. The selected local session hides the native cursor and paints the reference shape (the arrow on a 32px canvas with hotspot (8,5)). The arrow scope also sets the subtree text-selection highlight; see [Reference 4.0.0 additions](#reference-400-additions). `forceAll` changes cursor priority only; an explicit nested scope takes precedence, and scoped mode retains child MouseCursor contracts. No child widget inspection or gesture interception. Native/Web performance and latency profiling remain pending; this is a software cursor implementation.

### DatePicker
Use DateTime for single/month selection and DateTimeRange through explicit range constructors. `format` uses the core date tokens listed under [Reference 4.0.0 additions](#reference-400-additions). All dates are local calendar dates; month values normalize to day 1. Preview stays local until confirmation; Escape/outside dismissal discards it. Controlled null is distinct from uncontrolled state. Disabled dates cannot be committed, including via Today. The trigger and panel anatomy are shared with TimePicker; AnchoredPanel owns placement and cancellable 200 ms presentation, while each picker owns its pending value and keyboard behavior.

### Form
IslandForm owns an internal controller or borrows an explicit controller whose creator supplies initial values and disposes it. IslandFormField<T> binds a stable name to an explicit builder; values must match T. IslandFormTextField owns its editor and synchronizes programmatic fill/reset without remounting it. Use widget keys when reordering field subtrees. Validators return FutureOr<String?>; async work is invalidated by edits, reset, removal or disposal. Submit emits only a current complete snapshot. Child size/enabled overrides remain explicit; defaults come from Form. Returned maps are read-only; application values should be immutable. No child-type guessing, reflective prop injection or global form store.

Form labels activate only an explicit onLabelPressed callback. The text adapter connects it to its own FocusNode or a borrowed caller node; disabled fields do not activate labels. Borrowed nodes survive replacement and unmount.

### Upload
IslandUpload requires explicit file-selection and request callbacks. The controlled host owns immutable file snapshots and stable IDs; rejected insertion never starts a transfer. Serialized progress commits wait for parent acknowledgement so concurrent files do not overwrite each other. Accepted deletion and disposal cancel only this owner's requests. Preflight hooks are serialized and invalidated by disable/disposal. Late selection/preflight errors follow the same generation check. Pending removal results and errors also require the same current file source; clearing/replacing that file invalidates both. Current errors still report once. Disabling does not cancel an already accepted transport. Optional `progress` (`IslandUploadProgress`) replaces the uploading spinner with a bar or a background fill; see [Reference 4.0.0 additions](#reference-400-additions).

预检按顺序执行，禁用或卸载会使其操作世代失效，迟到的选择／预检错误不会再通知当前宿主。待决删除的结果与错误还必须匹配当前文件来源；清空或替换该文件会使两者失效。当前有效错误仍只报告一次；仅禁用控件不会取消已接受的传输。 The visual child slot is noninteractive content; the Upload surface owns activation.

The separate animal_island_upload_platform.dart entry provides Windows/Web file selection, drop and HTTP multipart transport. Endpoint and extra fields may resolve asynchronously; cancellation is checked after each await. Browser credentials are opt-in. Unknown Windows MIME filter mappings fall back to an unrestricted chooser; the component still filters actual selections. The file-only adapter does not support directory selection. SVG and raster previews are loaded lazily after preflight; thumbnailBuilder receives an explicit BoxFit and bounded constraints. Simulation is explicitly selected by the Gallery; it is never an implicit production transport.


Table row hover switches immediately as in the reference; focus outlines do not change row geometry or cell identity. Notification closeIcon is a visual slot centered at intrinsic width within a 22px action area. Its explicit child styles remain authoritative; use onDismiss for dismissal side effects rather than nesting a close action.

### Button state ownership
Button owns each variant color, border, depth and 250ms cubic transition. ActionSurface supplies activation, focus states and the shared per-state null-fallback rule; component recipes still own appearance. Focus indicators follow CSS `:focus-visible` in every control built on it: focus that follows a pointer press (the pressed control, or one focused by the action the press started) does not set `WidgetState.focused` until a key is pressed; keyboard focus sets it at once. 焦点指示遵循 `:focus-visible`：指针按下带来的焦点不显示指示，按键后显示。 Busy owns a disposable 2.5s clockwise 28px donut ticker, drawn in the glyph's own ink rather than the button foreground, and honors reduced motion; the host still owns the asynchronous operation. ButtonStyle instance values override the scoped theme, and explicit slot styles remain authoritative. Dashed borders reserve the same geometry as solid borders. A filled primary (and danger primary) draws its 2px border in its own resolved fill, as the reference `border-color` does, so the depth shadow carries the shape; ghost and busy keep their own borders and `ButtonStyle.side` still wins.

Card.onTap, Tag.onPressed and Table.onRowPressed may change between null and a callback without remounting opaque children. Child actions remain independent. Composite parents borrow the surrounding focus context for child traversal; disabling/removing a parent action does not revoke a child control focus. Passive parents add no keyboard target.

Tag defaults to soft, matching the live Gallery and pinned Tag.tsx. The reference API table incorrectly lists solid; actual behavior takes precedence. Request solid explicitly for filled tags. Close remains a separate 16px action; dashed borders reserve the same horizontal space as outlined. Button, Tag and Collapse share only the no-padding FocusOutline painter; color, shape, width, offset and timing remain component-owned. Collapse keyboard focus is the reference 1px black rectangular inset stroke clipped by the rounded surface.

Typewriter accepts optional strutStyle in both text and rich constructors. The caller owns line metrics; defaults remain Flutter Text defaults. The Gallery supplies its measured 21px description line box; explicit rich span styles remain intact.

Collapse owns inherited question/answer styles through ContentScope; opaque slots own their explicit line metrics and layout. Gallery StoryText is an owned plain-string leaf in example/lib/shared/story.dart, not a public library component. It derives strut and scaled CSS 1/64-pixel line-box heights from the enclosing component style, measures only its own string with TextPainter, and allows glyph paint to overflow the declared box. storyTextStrut is the shared Gallery factory also used by Modal/Drawer leaf renderers. These helpers never walk or rewrite opaque children and do not duplicate component font/color recipes. StoryText places its first baseline as Blink does for an explicit line-height (the primary font's rounded ascent plus the floored ascent half of the leading over the rounded ascent and descent) and paints each wrapped line at the CSS line pitch, where Flutter's paragraph rounds every line to whole pixels; the Gallery chart text (ChartLineText) uses it too. Matching declared rectangles does not establish pixel-identical text. Windows/Web visual verification remains pending.

### Modal / Typewriter explicit composition

IslandModal owns surface, title/body style defaults, scrolling and action placement; the title and action row are excluded from text selection. onClose is an Escape intent; there is no synthesized close icon. An empty actions list omits the footer. showIslandModal owns a root-Navigator route: default cancel/confirm close that route, custom actions retain host policy, barrier dismissal and Escape are independent, focus loops and returns to the trigger. Entry is300ms ease(.92→1), barrier250ms; exit immediate.

IslandTypewriter.builder(text, builder:) supplies the visible grapheme prefix to a caller-owned layout. It shares the plain/rich constructors' timer, replay, reduced-motion, semantics and disposal behavior. It never walks the Widget tree. An explicitly owned Gallery leaf renderer can use its shared storyTextStrut factory to derive forced strut metrics from inherited defaults; this does not change Modal tokens or explicit span styles, and does not establish identical engine glyph advances.

Modal 管理表面、标题/正文默认样式、滚动和操作区；onClose 仅为 Esc 意图，不生成关闭图标。showIslandModal 管理自身路由和焦点，默认操作只关闭其拥有的路由，自定义操作由宿主决定。Typewriter.builder 仅向显式布局提供已显示的字素前缀，沿用同一个计时器，不检查任意子组件树。

Modal semanticLabel explicitly names an opaque title slot without inspecting its widget tree. Title semantics remain a separate heading; dialog bounds follow the surface, not the full-screen route. / semanticLabel 为不透明标题插槽提供显式名称，组件不推断子树；标题保留独立标题语义，对话框边界对应表面而非整个屏幕。

Cursor composition around modal surfaces and barriers must preserve the route barrier hit target. Never put an opaque full-page cursor wrapper above that barrier. / 弹窗表面与路由遮罩分别组合 Cursor，不能让整页不透明命中区域遮住路由的点击目标。


Select shows its readable panel immediately in both `variant` placements and retains immediate exit; the reference opacity-only entry is superseded by the approved readable-motion rule. AnchoredPanel remains the shared overlay lifetime/placement owner; component motion parameters do not leak into Gallery. Clearing emits a null proposal and onClear once, preserves an open panel, and leaves commit authority with the host.

Select keyboard handling runs only for the trigger/search focus owner; clear owns its Enter/Space activation. Editing after a committed label starts a logical suffix query. During IME composition the native buffer and its original UTF-16 range stay intact; the field may temporarily retain the label prefix, and only commit/end normalizes it. onSearch receives the suffix once per changed logical query; normalization alone emits no duplicate. Active candidate keys belong to the text editor. Parent value changes keep the editing prefix bound to its original session, and focus-ending normalization cannot steal clear focus. Escape first clears a nonempty query, then closes. Trigger value/expanded/controlsNodes, list and clear have separate semantic owners. The non-search trigger also publishes focusability, primary focus and a focus action on its existing node; clear focus is independent and search uses its TextField. Disabled triggers omit the focus action. Flutter 3.47.3 exposes comboBox in the enum but rejects it in debug validation and leaves it unimplemented in Web; the current button/text-field fallback does not satisfy combobox AT acceptance.

搜索逻辑与输入法编辑缓冲分开：组合期间保留原始文字和UTF-16范围，onSearch仅收到新查询后缀；提交／结束后再去掉原选中标签前缀，不重复通知相同查询。候选按键归文本编辑器；父级改值不重定向已开始的组合会话，内部清除焦点也不会被结束会话的整理操作抢走。

Drawer composes Cursor around its owned mask and panel. `closeLabel` (String?, default null: `IslandLocalizations.close`) names the header close action. The body aligns to the start and the footer to the end of the inherited text direction; `placement` left/right stays physical. `semanticLabel` (String?, default null) names the dialog independently of its opaque title, which receives heading semantics. Supply the dialog name explicitly; the component never derives it by inspecting child widgets. The title default is28px/42px; leaf text may use an explicit strut to retain inherited metrics. Exit easing follows elapsed closing time; background depth remains DrawerHost-owned. Drawer and BackTop are page-level surfaces: each stays directly above the route that presents it, so a Modal or other route pushed later covers it; Cursor, Notification and Loading stay above every route. Order is restored after each Navigator change that rebuilds the Overlay, before the next frame for library Modal routes and one frame later for other routes.

Disclosure headers, picker triggers and the pagination size action expose expanded state on their named actionable node. Each component owns the state; the shared action owns its semantics. Child clear actions remain independent. Tabs emits stable values, never positional indices.

The original reference secondary-text and other contrast failures are preserved in docs/ACCEPTANCE.md. Necessary palette corrections are now authorized; current global implementation and validation remain in progress. IslandTokens separates brand fills (leaf, leafSelected, sun, danger) from readable content (link, onLeaf, onSun, dangerText, onDanger), with explicit focus, outline, inputSurface and onCanvas roles. IslandColorway.ink is for soft/paper surfaces; onAccent is for its accent fill. Foundation owns the fixed pair tables; components own state recipes. Transparent defaults support the documented product surfaces; arbitrary imagery or custom backgrounds require the host to supply a known surface and explicit style. Opaque child styles are never inspected or rewritten. Light/dark use the same schema, not parallel accessibility themes.

DatePicker and TimePicker retain an open panel on blur without a new control target, matching the pinned reference relatedTarget condition. Transfer to an external focusable control closes it; outside clicks still dismiss independently. This does not commit a pending value.

Picker footer action names occur once. Time options announce value and unit once; Input/date/time clear actions announce their action name without the decorative ×. This changes semantic output only, not visible captions or child event ownership.

### Reference motion and glyph checkpoint

Title: Live reference: layer/tab hover scales to1.06 over200ms ease without changing layout; ribbon remains static. Padding is1.6em/1.55em/1.5em for ribbon/layer/tab; tab adds0.4em left text margin and uses the paired Title palette foreground. Only ribbon has0.11em top optical offset. Explicit child styles/state remain authoritative. Reduced motion jumps to the target.

Collapse: Reveal uses300ms cubic(.4,0,.2,1); icon/color/leaf and answer bottom padding0..24 use250ms independently. Reversals start at rendered values, and the grid cannot shrink below its current padding. Rebuilds with unchanged target do not restart motion. Reduced motion synchronizes both timelines.

Checkbox: The shared choice renderer owns the pinned15x14 check path, size-dependent SVG fit,an immediately complete committed stroke and600ms decorative splash. Label500/.01em/1.5 line height; disabled colors and.55 opacity; focus is a separate2px semantic focus outline with2px gap. Host-controlled proposals never start selected motion until committed.

Radio: Uses the same choice glyph/typography/motion owner as Checkbox; group identity, selection requests and keyboard traversal remain Radio-owned.

These scoped repairs do not establish all-state or cross-engine raster acceptance.


Switch uses intrinsic label width above its52x28/38x20 minima, device-pixel-rounded2.5px borders, reference thumb insets,250ms cubic(.4,0,.2,1), separate2px focus outline with2px gap, and a600ms11px ring at full busy opacity. Disabled/busy inputs never commit requests; reduced motion stops the ring.

Title Gallery now includes all25 observed title instances (three random-color variants,13 palettes,three sizes,English and explicit ribbon/layer/tab sections). Gallery background wrappers remain Gallery-owned; all titles use the public component. Wide/narrow widget checks cover section presence and first-title placement; they do not close cross-engine raster acceptance.

IslandTheme.borderWidth(context, width) resolves a finite logical border width using the nearest MediaQuery DPR: nonpositive widths return zero; positive borders floor to physical pixels with a minimum of one pixel. Use it for custom frames that share the library border grid, not typography or spacing. No new helper namespace or internal Gallery imports.

Rate uses one selected-or-first Tab stop. Right/Up increase and Left/Down decrease the committed value, clamped to1..count; Home/End select endpoints. Rejected controlled proposals never become the keyboard arithmetic source. Only increases animate new stars, with350ms pop/60ms stagger and600ms final-star splash.

ActionSurface owns both checked and mutually-exclusive flags on its one semantic action node. ChoiceControl and Rate supply the latter; their former flag-only outer wrappers are removed. Radio/Rate own radioGroup roles; Checkbox remains independent.

- Fixed pale Card surfaces establish a light surface Theme for descendants while preserving other ThemeExtensions and explicit child styles. Card/Tag switch foreground/fill pairs atomically; transform/shadow motion continues. Transparent Tag uses its surface text role. Image/Tag two-tone focus does not infer background pixels. Loading decorative reversals shorten by remaining distance; a separate exit timer owns removal and reactivation cancels it. Necessary content/backing stay opaque, with background pointer/focus/semantics blocked until removal.

Gallery token swatches project IslandTokens.light directly; Title captions reuse public colorway foregrounds over their patterned demo surfaces. / Gallery 色块直接投影 IslandTokens.light；Title 小字复用公开色板的可读前景色。

Tabs and Pagination atomically pair selection/hover fills with owned foregrounds and focus. Transparent pagination labels inherit theme roles; fixed light inputs/popups retain light surface recipes. Tabs shadow and pagination arrow rotation remain animated. / Tabs 与 Pagination 的选中填面、前景及焦点原子配对；透明说明跟随主题，固定浅色输入及弹层保留浅表面配方。


### Approved readable motion / 已批准的可读动效

One readable motion policy: necessary text, numbers, icons, actions and their backing/boundaries stay opaque and contrast-compliant on every entry, exit, reversal and interrupted frame. Atomic paired colors replace unsafe color interpolation. Modest displacement, scale and decorative motion remain; decoration must not invalidate the actual content background. Reduced motion settles the same state machine. One content subtree and lifecycle per owner; no animation clones, opaque-child inspection, parallel variants or transition contrast exemption. See docs/DESIGN.md. Loading retains its blocking opaque surface until removal; fadeDuration controls decorative exit and removal, while reduced motion completes immediately. Historical fade observations are superseded by this approved rule, not deleted evidence.

SurfaceMotion is internal presentation only (one subtree, displacement and modest pulse); component owners keep controllers, display lifetime and callbacks. ViewportOverlay places semantic blocking outside captured locale boundaries only when its owner declares background unavailable. Badge retains wrapped content through zero visibility; CountUp keeps builder identity and900ms celebration display in reduced mode.


### Readable-motion counter-audit followup

Input focus, range placeholder/hover, Avatar overflow, Table loading and CountUp celebration now use readable pairs on their actual owned surfaces. Upload supplies opaque status/action backings over arbitrary thumbnails and theme-aware transparent tips; hidden hover actions reject pointer hits. Date/time navigation and footer controls paint focus without layout changes. Image/Upload preview routes share presentation-only opaque displacement, while components keep route lifetime and content ownership. Badge/IconButton descriptions reuse IslandTooltip. The close SVG changes only its X stroke to #B03038; provenance records the transformation. Drawer reduced-motion settling runs after build. These authorized color/motion differences retain the original thresholds and do not establish exhaustive state or assistive-technology acceptance.

Already named actions can set IslandTooltip.excludeFromSemantics to omit its duplicate description; child semantics remain intact. Preview owners forward local reduced-motion changes to the same route, which captures inherited themes at presentation.


Image preview close uses the pinned16x2 rounded crossed bars and150ms reversible ease scale; its readable gray surface and separately backed focus outline stay opaque. Input visual hint/label no longer duplicate its stable accessible name. Gallery Input supplies the reference full-width brown-pattern Card,12px top gap,20px padding and18px radius through public Card composition; IslandCardTheme.style.borderColor is the border override owner. Gallery header descriptions also use IslandTooltip.

### Atomic theme regions and field feedback
For runtime light/dark changes, use `IslandThemeHost(data: targetTheme, child: content)` inside `Scaffold.body` or the existing Material content. Pass the application's already-resolved target ThemeData, not an upstream AnimatedTheme intermediate frame. The host owns one opaque paper surface and synchronously installs Theme, default ink and IconTheme. It stores no theme mode or controller and does not inspect children. Nested caller-owned Scaffold/Material/AnimatedTheme or explicit styles start a new painting boundary. Static reference Gallery surfaces retain their backgrounds.
Input owns one FormField and TextField; controller/selection/focus survive helper/error and theme changes. Fill, border and helper/error switch atomically outside InputDecorator's implicit fade/interpolation. Validation/reset/controller replacement and error live-region semantics remain with the field. Countdown settles its existing digit timeline when reduced motion starts; restoring motion cannot resume an obsolete transition.

### 原子主题区域与输入反馈
运行时切换明暗主题时，在 `Scaffold.body` 或已有 Material 内容内部使用 `IslandThemeHost(data: targetTheme, child: content)`，传入应用已经解析好的目标 ThemeData，不能传上游 AnimatedTheme 的中间帧。宿主只负责一块不透明纸色底板和同步更新的 Theme、默认文字与图标；不另存主题模式或动画控制器，不检查子内容。调用者嵌套的 Scaffold/Material/AnimatedTheme 或显式样式构成新的绘制边界。静态参考 Gallery 保留已有底色。
Input 保留一个 FormField 和 TextField；辅助/错误消息与主题切换不丢控制器、选区和焦点。填色、边框、辅助/错误行原子切换，不使用 InputDecorator 的默认淡入和插值；校验、重置、外部控制器替换及错误 live-region 语义仍由输入框负责。Countdown 开启减少动态效果时结算原数字时间线，恢复动效不会续播旧过渡。

Fixed light surfaces use one internal LightSurfaceScope for readable token/text/icon defaults while preserving unrelated extensions and explicit child styles. ContentScope defaults IconTheme color to its explicit text role unless the slot supplies a distinct icon role. Card, Drawer, Modal, Notification, Tooltip and Table share the fixed-surface mechanism; Badge/Title/Countdown, CountUp, Select, Tabs and Loading pair icon defaults with their owned text roles; Avatar icons use the reference #2A2A2A icon ink, separate from its text role. This scopes inheritance; it never inspects or rewrites child widgets. 固定浅色表面统一提供可读的语义主题；默认图标跟随对应文字角色（Avatar 图标使用参考 #2A2A2A），显式子样式不被覆盖。

Tag owns its close-state colors: hover atomically pairs colorway.ink with colorway.soft; resting close glyphs use the Tag foreground (per-hue on transparent variants). The16px target, separate keyboard/parent dispatch and host-owned removal remain unchanged. Explicit opaque child styles/state are preserved.

CodeBlock uses one `IslandCodeBlockStyle` for instance and `IslandCodeBlockTheme.style` overrides: backing, base foreground, border, lexer syntax roles and copy-action state colors share one rendering path. Typography belongs to `style.textStyle`; base ink belongs to `style.foregroundColor`, and highlighted tokens to `style.syntaxColors`. Explicit TextStyle.foreground Paint retains Flutter precedence and caller ownership; it is not inferred as a semantic Color pair. Shell `//` comments are italic at weight 400 in the comment role colour, as the reference shell highlighter; shell `#` comments and Dart and JavaScript comments stay upright. Changing to plain language is not a theming repair. Configure the actual color pair; the library does not guess or silently correct arbitrary caller colors. Styling/state support is owned by [the CodeBlock contract](../components/codeblock/contract.json). Carousel reuses the existing light-surface scope for its fixed pale slide backplane, preserving unrelated theme extensions and explicit opaque slide styles/state. ActiveStack still owns active-only painting/hit/semantics; Carousel owns selection, timers and focus.

Card, filled Tag, Title and Select popup now scope nested public controls to their explicitly known surface foreground. Transparent Tag keeps ambient semantic roles without replacing its child subtree. Icon currentColor inherits IconTheme unless color is supplied; internal multicolor artwork remains asset-owned. All 50 unfilled glyphs bind necessary strokes to currentColor while the pale spinner track stays decorative; the current catalog has 709 glyphs. Explicit child styles and caller-owned custom surfaces remain the caller’s responsibility. Windows/Web live interface acceptance remains pending; screen-reader validation is excluded by the current user scope decision.

Card、填充 Tag、Title 与 Select 弹层为嵌套公共控件提供已知表面的配对前景色；透明 Tag 沿用宿主语义角色，不替换子树。Icon 的 currentColor 优先采用显式 color，其次继承 IconTheme；多色资产的内部颜色仍归资产所有。16个无内部填色图标的必要描边继承 currentColor，spinner浅色轨道保留为装饰；当前目录为163个图标。显式子样式和自定义底色由调用者负责配对。Windows/Web 现场界面仍待验收；读屏验收已按当前用户范围决定排除。

IslandDialogRoute is the public shared route for caller-owned preview/alert content. Push it on the root Navigator and retain its identity for exact-route cleanup. It captures caller themes and supplies opaque displacement and reduced-motion settlement; the builder owns dialog surface, semantics and actions. Gallery Form/Notification keep their existing AlertDialog adaptations, Upload keeps its560px normal IslandModal, and core Image/Upload reuse this same route. The old internal route name/path is removed. showIslandModal retains its independently observed game-dialog scale/timing. Real platform callback geometry and input acceptance remain pending; screen-reader validation is excluded by the current user scope decision.

IslandDialogRoute 是调用者自有预览/提示内容的公共共享路由。应推入根 Navigator 并保留路由身份，以便只清理本实例。路由捕获调用者主题，统一提供不透明位移和减少动态时的结算；内容、表面、语义和操作仍归 builder。Gallery Form/Notification 保留现有 AlertDialog 适配，Upload 保留560px普通 IslandModal，核心 Image/Upload 复用同一路由。原内部路由名称及路径已移除。showIslandModal 保留已独立观察的游戏弹窗缩放和时序。真实平台的回调几何与输入仍待验收；读屏验收已按当前用户范围决定排除。

The fixed foundation paired foregrounds also cover nested text-button pressed beige and ghost-button8% mint hover composition. Nine onAccent, seven Title and three patterned-paper foreground entries were deepened after396 measured failing frame checks across1092 recipes; fills, hover overlays and motion are retained. The complete old/new pairs and actual backings are registered under A11Y-023; static default contrast is not a substitute for these state checks.

固定基础配对前景色同时覆盖嵌套文字按钮按下时的米色底板，以及幽灵按钮悬停时8%薄荷色叠层。1092种配方中396个过渡状态检查失败后，统一加深了9个 onAccent、7个 Title 和3个纸纹前景色条目；填色、悬停叠层与动效保持。完整新旧色、实际底色和比值登记于 A11Y-023；默认静态对比度不能替代这些状态检查。

On the earlier 163-asset catalog, 16 glyphs without an internal filled region inherited their necessary strokes from currentColor (explicit color, then IconTheme). The nine additional node-level transformations follow165 measured failing paint/background pairs across256 rendered contexts; only the pale spinner track remains decorative. Geometry, widths and all 147 filled assets of that catalog remained unchanged; the 1.14.0 import covers 50 unfilled and 659 filled glyphs under its own rules (see MAINTENANCE). Filled glyphs still need paint-order/adjacency review. This is one renderer with targeted owned-asset edits, not a blanket color filter or a second style mode.

原 163 个资产中，16个无内部填色图标的必要描边曾统一继承 currentColor（显式 color 优先，其次 IconTheme）。本次新增的9个资产逐节点改色依据256个实际渲染上下文中的165组失败配对；仅 spinner 浅色轨道保留为装饰。几何、描边宽度及该目录其余147个有填色资产保持；1.14.0 导入按自身规则覆盖 50 个无填色与 659 个有填色图标（见维护说明）；有填色图标仍待绘制顺序与邻接背景审查。这是单一渲染器的定向自有资产修复，不采用整图滤色或另一套样式模式。

Anchored panels share one actual-Overlay layout owner for Select, DatePicker, TimePicker, Pagination and Tooltip. A fitting reference attachment keeps its position, gap, shape, color and content. Only an overflowing result is moved inside the viewport; the existing available-width constraint applies when content cannot fit. The real child is laid out once, with no post-frame size guessing, cloned content, Gallery override or parallel positioning path. Components retain selection, focus, lifetime and scrolling: Select reveals its active keyboard option; a narrow single calendar scrolls horizontally, range calendars retain their existing horizontal scroll, and short time/long tooltip panels scroll vertically. Explicit opaque child styling and state remain authoritative. This is the user-approved limited usability deviation from the reference overflow defect, not a claim of exact parity or complete platform acceptance.

Select、DatePicker、TimePicker、Pagination 与 Tooltip 共用唯一的实际 Overlay 布局所有者。参考定位能放下时保留原位置、间距、形状、配色与内容，仅在实际越界时把弹层移回视口；内容确实放不下时沿用可用宽度约束。实际子树只布局一次，不猜测下一帧尺寸、不克隆内容、不做 Gallery 特例或并行定位路径。选择、焦点、生命周期与滚动仍归组件：Select 让键盘活动项进入可视区；单月日历过窄时可横向滚动，范围日历保留原横向滚动，短视口时间面板和长 Tooltip 可纵向滚动。显式不透明子样式和状态仍由调用者拥有。这是用户批准的限定可用性差异，不能宣称该越界状态与参考完全一致，也不代表平台整体验收通过。

Vertical popup height follows the available attachment-side space so the original trigger remains usable; fitting geometry receives no extra offset. Select owns and disposes its list scroll controller, reveals the committed row on list attachment and moves only that list for keyboard activity, preserving caller scroll positions.

垂直弹层按所附方向的可用空间约束高度，使原触发控件保持可用；能放下的定位不增加额外偏移。Select 自己创建并释放列表滚动控制器，在列表接入时显示已提交选项，键盘活动项仅滚动自己的列表，不改动调用者的滚动位置。

Modal Tab traversal consumes forward and reverse keys even when a closed loop keeps the same target or contains no actions. One shared boundary in the existing action module delegates order to the existing FocusScope, owns one skipped non-semantic target for an otherwise empty scope, and removes its borrowed-scope listener and owned node on disposal. It does not inspect children, add another FocusScope or replace a caller-owned focus target. IslandDialogRoute now defaults explicitly to TraversalEdgeBehavior.closedLoop; an explicitly supplied non-closed-loop policy, including null inheritance from Navigator, remains authoritative. Drawer, Loading, showIslandModal and the shared preview/alert route consume this same behavior. Actual Web keyboard and Windows/AT validation remain separate from widget tests.

模态闭环即使保持同一目标或没有操作控件，也消费正向和反向 Tab。现有动作模块中的同一边界把顺序交给原有 FocusScope，仅为原本为空的 Scope 创建一个跳过遍历且不产生语义节点的内部焦点目标，并在卸载时移除借用 Scope 的监听、释放自有节点。不检查子内容、不增加第二个 FocusScope、不替换调用者的焦点目标。IslandDialogRoute 现明确默认 TraversalEdgeBehavior.closedLoop；调用者显式传入的非闭环策略（包括 null 以继承 Navigator）仍然有效。Drawer、Loading、showIslandModal 和共享预览/提示路由复用同一行为。真实 Web 键盘与 Windows/辅助技术验收独立于 Widget 测试。

[Gallery parent layout authority](DESIGN.md#gallery-parent-layout)

[Gallery parent layout authority](DESIGN.md#gallery-parent-layout)

Select completes keyboard focus after popup presentation using the latest focus history. Pointer opening, selection, Escape and clear keep keyboard input usable; Tab retains its destination, including the separate clear action. A single cancellable completion after portal attachment/removal restores focus only when it has fallen to the framework root scope and the app is active. Explicit controls and caller-owned scopes remain authoritative. Disable, borrowed-focus replacement and unmount cancel stale completion. No DOM patch, polling, global keyboard interception or additional FocusScope is used.

Select 在弹层呈现结束后按最新焦点历史完成键盘焦点交接。鼠标打开、选择、Escape 和清除后可继续键盘操作；Tab 保留其目标，包括独立清除按钮。弹层接入或移除后的单次可取消回调，仅在应用处于活动状态且焦点落到框架根作用域时恢复焦点。明确的控件及调用者自有作用域优先；禁用、替换借用焦点及卸载会取消过期回调。不修补 DOM、不轮询、不全局拦截键盘、不增加 FocusScope。

Radio and Checkbox groups expose optional spacing: a finite nonnegative gap, default16 horizontally and12 vertically. The same gap governs wrapped rows; selection and focus ownership remain unchanged. Gallery supplies20 for the first controlled example, uses the existing demo surface and the recorded initial values. Single-line Input hints remain single-line with adornments; maxLines explicitly governs multiline hints.

Radio 和 Checkbox 组提供可选 spacing：有限非负间距，水平默认16、垂直默认12；换行后的行间距沿用同一个值，选择与焦点所有权保持。Gallery 首个受控示例传20，复用已有示例底板并恢复参考初始值。Input 单行占位文字在有前后缀时仍保持单行；多行占位由显式 maxLines 控制。


Table column.width is fixed and supports constraint-dependent content; preferredWidth is mutually exclusive and shrinks to finite intrinsic content minima. Headers default to no wrapping. The single registered-cell layout owns both kinds and reacts to child-only resizing. Gallery sizing and spatial diagrams follow [Gallery parent layout authority](DESIGN.md#gallery-parent-layout). Typewriter examples use explicit16px leaves and8px inter-line gaps.

Table 的 column.width 为固定宽度，可承载依赖约束的内容；preferredWidth 与其互斥，可收缩至有限的内容最小宽度。表头默认不换行，列几何仍由同一注册单元格布局负责，并响应子项独立尺寸变化。Gallery 尺寸及方位图遵循上述父布局权威；打字机示例显式使用16px文字和8px行间距。


Pagination layout authority: `components/pagination/contract.json` (same component owner; fitting sizing and below-minimum wrapping).

Pagination 布局权威：`components/pagination/contract.json`。


Stamp Image matches actual final-mask compositing: opaque paper and centered5px-radius holes at16px pitch, including partial corner holes, with no external filtered shadow. Gallery captions keep the full declared frame width and explicit observed line boxes. This corrects reference parity rather than changing the color policy.

邮票 Image 按实际最终遮罩合成：不透明纸面、居中的5px半径/16px孔距，以及跨越角落的部分齿孔；遮罩外不保留滤镜阴影。Gallery 说明跟随完整相框声明宽度，并使用已观察的明确行高。这是参考还原修正，不是配色例外。


The catalog layout followup keeps each owner explicit. Pagination fitting/wrapping/alignment follows `components/pagination/contract.json`; Table requests centerEnd. Tabs proportionally shrinks each capsule's content contribution, preserves padding and intrinsic minima, and stretches the capsules to the tallest wrapped label. Opaque labels keep their keys, styles and lifecycle; a caller controls their line-break opportunities. The Gallery's known Chinese tab labels explicitly include zero-width break opportunities to reproduce CSS CJK wrapping without inspecting arbitrary children. Divider repeats complete size+gap cycles with no final connector; tiled waves retain the centered reference phase.

IslandTheme.codeFontFamily is the package-qualified bundled Fira Code family. CodeBlock and Gallery icon identifiers use it with zero default letter spacing; explicit CodeBlock.style.textStyle controls typography; the style foreground and syntax roles own ink. Fira Code is a project resource, not an installed system font. Arimo is a Gallery-only fallback for the reference's Arial native-control examples. docs/font-resources.json binds upstream commits, unchanged font bytes and OFL notices. Fonts/engine raster differences remain separately reviewable; neither font packaging nor widget tests establish whole-library visual acceptance.


目录布局修正保持所有者清晰：Pagination 容纳、换行及对齐遵循 `components/pagination/contract.json`，Table 选择 centerEnd。Tabs 按各胶囊的内容宽度比例收缩，保留内边距和固有最小值，并将各标签拉伸至最高换行标题的高度。不透明标题保留键、样式和生命周期，换行机会由调用者决定。Gallery 自己拥有的中文标题显式声明零宽换行机会，以映射 CSS 中文换行；公共组件不检查任意子内容。Divider 只重复完整的 size+gap 周期，不留下末端连接线；波纹保留参考的居中平铺相位。

IslandTheme.codeFontFamily 是包内 Fira Code 的完整字体族名。CodeBlock 与 Gallery 图标标识使用它，默认字距为零；显式 CodeBlock.style.textStyle 控制字形，style前景与语法角色拥有文字颜色。Fira Code 只是项目资源，不安装系统字体。Arimo 仅作为 Gallery 原生控件示例的 Arial 后备字体。docs/font-resources.json 绑定上游提交、未修改的字体字节及 OFL 声明。字体及引擎栅格差异仍单独核验；打包字体和组件测试不代表整库视觉验收通过。

Necessary glyph strokes on transparent regions now inherit the existing currentColor role through a reviewed per-element map in docs/icon-paint-roles.json; filled internal artwork remains asset-owned. Off slashes use #B03038 on their own cream backing. These are registered contrast differences, with unchanged path geometry and no runtime background guessing.

透明区域上的必要图标线条按 docs/icon-paint-roles.json 逐元素映射继承已有 currentColor 角色，内部多色插画仍由资产拥有。关闭斜线在自身奶油色底面上使用 #B03038。以上为已登记的必要对比度差异，路径几何保持，不在运行时猜测背景。


### Catalog measured layout followup

CodeBlock.padding is an optional content inset applied inside the horizontal scroll region, as the reference `<pre>` padding; null retains the copyable-dependent default, whose copy-action reserve is at the scroll end, so at rest the code runs under the copy button. Explicit insets must reserve space for a visible copy action. The Home consumer requests28px horizontal/20px vertical,13px/1.8 text, zero margin and max600px width. Progress info inherits16px/1, weight700 and0.32px letter spacing; explicit opaque info styles remain authoritative. No public slot is inspected or rewritten.

Gallery-only layout fixes map measured CSS margin collapse, row stretching, owned text line boxes and initial example configurations. The native static capture waits for BackTop's known initial timer before positioning and asserts every actual captured scroll offset. Capture success and widget tests do not establish complete visual acceptance.


### 目录实测布局后续修正

CodeBlock.padding 可显式指定内容内边距，位于横向滚动区域内部（同参考 `<pre>` 内边距）；null 保留依复制按钮状态决定的默认值，其复制按钮预留位于滚动末端，静止时代码在复制按钮下方延伸。显式内边距需为可见复制按钮留出空间。首页消费者使用水平28px/垂直20px、13px/1.8文字、零外边距及最大600px宽度。Progress信息默认16px/1、字重700、字距0.32px；不透明内容的显式样式仍优先，不检查或改写公共插槽。

Gallery布局修正对应实测CSS外边距折叠、同一行卡片拉伸、自有文本行框及示例初始配置。原生静态截图先等BackTop已知的初始计时结束，再定位并断言每张截图的实际滚动位置。截图成功与组件测试不代表完整视觉验收。


Filled icon artwork separates host-facing contextual contours from interior fixed drawing ink. docs/icon-paint-roles.json records the reviewed element indices; geometry is unchanged. Interior marks on their own opaque backings do not inherit a pale host color. Named raster assertions verify actual backing colors and the3.0 threshold across30 host/Card contexts. Facial and heat details have individually required roles; material seams/highlights retain provenance without a blanket necessary-mark exemption. The named probes do not certify every glyph adjacency or complete visual acceptance.


有填充图标分别维护面向宿主的上下文轮廓与内部固定画笔。docs/icon-paint-roles.json 记录逐图元审查清单，不改几何。位于自身不透明底色上的内部标记不继承宿主浅色描边。具名像素断言在30种宿主/Card上下文中同时核对真实底色与3.0门槛。面部和热气细节按逐项必要角色验收；材质接缝与高光保留素材来源，不构成必要标记的整类豁免。具名采样不代表每个图标邻接色或完整视觉验收通过。


Necessary filled-glyph roles (current2026-10-17): eyes, beaks, eye stalks, steam, connectors, off slashes and the coffee-cup heart are required marks. Brown-faced ink is strengthened to black; navy-faced eye rims use white and beaks keep their own yellow/coral. Exposed steam/connectors inherit currentColor. Off slashes use currentColor on the host and existing danger #E05A5A clipped to the original owned body. Snail eye stalks retain dark ink only over the owned green head. The original geometry and widths are unchanged; static local SVG clip/use references share paths, with no runtime background inference. The host-contour/closed-silhouette matrix (655 of the 659 filled glyphs at v1.14.0, 147 on the earlier catalog; the four O7 silhouettes are listed in the test with their reasons) is separate from individually named interior role probes and is not blanket certification of every artwork adjacency or browser state.

有填色图标的必要角色（当前2026-10-17）：眼睛、喙、眼柄、蒸汽、连接线、关闭斜线和咖啡杯爱心均为必要标记。棕色脸部画笔加强为黑色；深蓝脸部眼圈使用白色，喙保持自身黄色/珊瑚色。外露蒸汽、连接线继承currentColor。关闭斜线在宿主上继承currentColor，在原有自有图形内部裁切使用既有危险色#E05A5A。蜗牛眼柄仅在自有绿色头部保留深色画笔。原几何和描边宽度不变，静态SVG局部clip/use共享路径，不在运行时猜测背景。宿主轮廓/封闭剪影矩阵（v1.14.0 下为 659 个有填色图标中的 655 个，原目录为 147 项；四个 O7 剪影及原因列在测试中）与逐项内部语义采样分开，不代表每个插画邻接色或浏览器状态均已通过。

The same required connector rule covers the original apple stem and balloon string: currentColor on the exposed host, with unchanged geometry. The public-render matrix additionally checks 65 individually named semantic probes at48px (71 before the naive-icons 1.14.0 import removed those of users, user and user-plus); prior named own-backing and transparent-role assertions remain binding.

同一必要连接线规则也覆盖原有苹果茎和气球绳：外露宿主区域继承currentColor，不改几何。公共渲染矩阵另在48px逐项检查65个具名语义采样（naive-icons 1.14.0 导入前为71个，users、user、user-plus 的采样随之移除；其余部分采样在重绘图标上失败，保持失败）；此前具名自有底色和透明区域断言仍然有效。


Canonical scene SVGs expand their finite circle tiles during the existing offline asset import. Original dot geometry, opacity, colors and clipping remain; no runtime shader fallback, renderer fork or parser-limit relaxation is introduced. Validate the existing four packaged-scene decode oracles in actual Windows and Web engines, not only the VM.

规范场景 SVG 在现有离线素材导入流程中展开有限的圆点平铺，保留原圆点几何、透明度、配色与裁剪；不引入运行时回退、渲染器分支或解析上限放宽。现有四个打包场景解码用例必须在真实 Windows 与 Web 引擎复测，不能只依赖 VM。

Optional Card/Tag activation preserves independently named child focus through resumed-view reconciliation after semantic layout. Tabs preserve the focused value through header reorder; explicit external focus wins. Search Select keeps the named editable node separate from changing popup metadata.

Card／Tag 切换可选父操作时，在语义布局后整理当前活动视图，保留独立子控件焦点。Tabs 重排后按值保留焦点，显式外部焦点优先。可搜索 Select 将具名编辑节点与变化的弹层元信息分开。

Gallery leaves semantics activation to Flutter/platform demand instead of unconditionally forcing Web accessibility text editing. Semantic metadata remains in the widgets; semantic contract tests enable it explicitly. Normal Web editing retains native composition and first-input behavior. Reader execution remains excluded.

Gallery 由 Flutter／平台按需启用语义，不再无条件强制 Web 无障碍文本编辑路径。控件语义元数据保留，语义契约测试显式启用；普通 Web 输入保留原生组合与首次输入行为，读屏执行仍排除。

When search becomes disabled, its native editing client is retired before the committed host label replaces a composition buffer. Deferred restoration uses the latest label and is cancelled by re-enabling, a newer host update or disposal; it emits no selection proposal and takes no focus.

搜索框被禁用时，先退出原生编辑连接，再以宿主已提交标签替换组合缓冲；延后整理使用最新标签，重新启用、新宿主更新或卸载会取消旧回调，不提出选值请求或抢焦点。

Select filtering opts out of native autofill forms: its query is transient option search, not a saved form field. Clear-slot geometry changes must not trigger autofill focus changes during disable.

Select 的临时选项搜索不参与原生自动填充表单，避免清除按钮改变编辑框几何时触发表单切焦点并干扰禁用。

A pending presentation-focus recovery survives benign host/theme rebuilds while its child/header owner is unchanged. New recovery ownership supersedes the previous request; replacement, removal, disposal, inactive view and explicit external destinations retain priority. Rebuilding alone does not cancel an otherwise valid request.

两帧呈现焦点整理期间，若子控件／页签所有者未变，普通宿主或主题重建不会取消有效恢复。新所有者取代旧请求；替换、移除、卸载、非活动视图和显式外部焦点仍优先。

Locale acceptance covers the declared English/Chinese internal action defaults and inherited direction/text scale. Application copy and the Chinese reference Gallery remain caller-owned; no automatic translation of opaque content is promised. The named localization layout oracle checks both delegates, literal action labels, RTL at2x in a375px host, long content and paging proposals; target execution evidence is recorded separately.

本地化验收覆盖已声明的英文／中文内部操作默认文案及继承的方向、字号缩放。应用文案与中文参考Gallery仍归调用者，不承诺自动翻译不透明内容。具名布局回归检查两种delegate、固定操作文案、375px宿主内RTL与2倍字号、长内容和分页请求；目标平台执行证据另行记录。

Independent Card/Tag/Table child focus attaches to the existing caller Focus node, including a FocusScope; if no inherited focus exists it uses the existing manager root. A scope boundary must not silently place the child beneath the optional parent detector or paint parent focus over child focus. One shared ActionSurface owns this fork; no new scope or copied child subtree is introduced.

Card／Tag／Table 的独立子焦点挂接到现有调用者 Focus 节点（包含 FocusScope）；没有继承节点时使用现有管理器根节点。作用域边界不能悄悄把子焦点挂回父操作检测器，或用父焦点描边覆盖子焦点。该隔离仅由共享 ActionSurface 负责，不新建作用域或复制子树。

Closed retained Drawer excludes its whole viewport entry, including inherited locale wrapper semantics. First host clicks remain reachable with semantic presentation active; the existing closed subtree remains mounted. / 关闭抽屉排除整条视口浮层及语言包装语义，首击可到达宿主；内部状态仍保留。


## Home host and photo gradient / 首页宿主与照片渐变 (2026-10-18)

Current Gallery Home/Carousel presentation and named contrast exceptions follow [the DESIGN authority](DESIGN.md#home-host-and-photo-gradient). This reference is not a new platform acceptance or a global contrast waiver.

首页／轮播的现行呈现规则与具名对比度例外统一引用[DESIGN权威](DESIGN.md#home-host-and-photo-gradient)；此引用不构成新增平台验收或全局对比度豁免。


Surface sampling / 表面采样 authority: [DESIGN](DESIGN.md#surface-sampling). Platform results remain source-bound in the sole audit record; this contract update is not acceptance.


Button busy is a fixed component-owned surface recipe, independent of global brand leaf in both host themes. Customize its color pair through existing IslandButtonTheme.style / IslandButton.style backgroundColor, foregroundColor and side; explicit child styles stay authoritative. Button busy为组件自有固定表面配方，两种宿主主题均与全局品牌leaf分开；通过既有主题／实例ButtonStyle共同定制配对，显式子样式保持优先。 See [current color contract](DESIGN.md#original-color-restoration).

Busy content uses the existing fixed-surface semantic scope for default nested controls while retaining unrelated extensions and explicit child styles. Busy 内容通过既有固定表面作用域提供嵌套默认角色；其他主题扩展、子树身份与显式样式保持。


<a id="color-customization"></a>
## Color customization ownership / 颜色自定义职责

Card and CodeBlock now expose component-sized style data used by both instance and theme overrides, with one recipe/render path. Source declarations own signatures; [Card](../components/card/contract.json), [CodeBlock](../components/codeblock/contract.json) and [Button](../components/button/contract.json) contracts own exact style support and precedence. For supported state properties, an instance's non-null value for that state wins, then a non-null theme value, then the default. Transparent is an explicit value. TextStyle merges typography; resolved foreground replaces textStyle.color for base Color ink. Explicit textStyle.foreground Paint retains Flutter precedence and caller ownership rather than becoming a semantic Color role. Explicit opaque child styles and assets stay authoritative.

Card 与 CodeBlock 的实例／主题现在共用各自小型样式数据和唯一配方／绘制路径。声明拥有签名；[Card](../components/card/contract.json)、[CodeBlock](../components/codeblock/contract.json)、[Button](../components/button/contract.json) 契约拥有准确样式支持与优先级。已支持的状态属性逐状态取实例非空值、主题非空值、默认值；透明不是空。TextStyle 合并字形，已解析前景替换 textStyle.color 作为基础Color文字；显式 textStyle.foreground Paint 保留Flutter优先级和调用方所有权，不自动成为语义Color角色；opaque child 显式样式和素材仍优先。

Default colors behind these styles and all other component recipes are internal named tokens (`lib/src/foundation/recipes/`, primitives in `palette.dart`); the public color surface is unchanged: IslandTokens, IslandColorway, IslandBackgroundType and the existing style/default parameters. 这些样式及其他组件配方的默认色均为内部具名令牌；公共颜色接口不变。

`IslandSurfaceTheme` is explicit data, not a new scope: brightness plus the existing IslandTokens recipe. Card carries it through the existing LightSurfaceScope for nested controls while passive slot ink is separate. Without it, existing known-light protection stays intact. It does not infer color brightness, clone custom brand defaults, or restyle descendants. Arbitrary custom pairs still require validation against actual alpha/backing and state.

`IslandSurfaceTheme` 只是明确亮度与既有 IslandTokens 的数据，不是新增作用域。Card 经既有 LightSurfaceScope 传递嵌套控件配方，被动插槽前景分开；未指定时保留已知浅表面保护。不推断亮度、不自动复制全部品牌值、不改写后代；自定义配对仍需结合真实 alpha／底色和状态验证。

Atomic pre-release migration: old Card color/textStyle and CardTheme color/borderColor/textStyle move to the corresponding style roles; typography stays in style.textStyle while ink moves to style.foregroundColor. CodeBlock backgroundColor/textStyle likewise move to style; highlighted syntax remains configured through syntaxColors rather than changing language. All maintained consumers are migrated; no legacy aliases or parallel formats remain. Layout padding/radius retain their existing owners.

发布前一次迁移：Card 原 color/textStyle 及 CardTheme 原 color/borderColor/textStyle 改为相应 style 角色，字形在 style.textStyle，颜色在 style.foregroundColor。CodeBlock 原 backgroundColor/textStyle 同样迁入 style，高亮通过 syntaxColors 定制而不是换语言规避。维护消费者已同批迁移，不保留旧别名或双格式；padding／radius 的布局职责保持。


### Fixed palette references / 固定配色引用

Fixed-pair decisions do not add constructor parameters. Public signatures remain in exported declarations; component contracts own supported customization. See the [fixed-pair decision authority](DESIGN.md#shared-accent-foreground) and [independent Title role policy](DESIGN.md#title-foreground).

固定配对决定不增加构造参数。公开声明拥有签名，组件契约拥有定制能力；配对处置只引用[固定配对设计决定](DESIGN.md#shared-accent-foreground)及[独立Title角色规则](DESIGN.md#title-foreground)。

<a id="dashed-stroke"></a>
## Dashed contour drawing / 虚线路径绘制

[`IslandDashedBorderPainter`](../lib/src/foundation/dashed_border.dart), exported by the public root, is the shared `CustomPainter` for an explicit `OutlinedBorder` shape and stroke recipe. Its declaration owns the constructor/defaults. It obtains the outer shape path inside the size deflated by half the stroke width, then paints only that contour; it adds no layout, clipping, fill, input, semantics or child lifecycle. Shape, color, width, dash/gap and state remain with the consuming recipe. Component variants and Gallery frames do not own another path-segmentation loop.

Each contour starts a full dash at distance zero, independently of previous contours. The final dash is clipped to the contour length; empty contours paint nothing and open contours are not forced closed. Stroke width zero uses Canvas hairline behavior. Dash must be finite and positive; gap and stroke width must be finite and nonnegative. These caller preconditions are asserted in the const constructor. Inputs and shapes must be immutable for CustomPainter repaint comparison. Changes to any drawing input repaint the same content subtree; application slots remain opaque. Explicit custom recipes have no automatic contrast certification.

公共根入口导出 [`IslandDashedBorderPainter`](../lib/src/foundation/dashed_border.dart)，作为给定 `OutlinedBorder` 形状及描边配方的共享 `CustomPainter`；构造签名与默认值以声明为准。它在尺寸内按描边半宽内缩后取得形状外路径，只绘制该轮廓，不增加布局、裁切、填充、输入、语义或子内容生命周期。形状、颜色、宽度、dash/gap 和状态仍由消费者配方负责，组件变体及 Gallery 示例框不再各自维护切段循环。

每个轮廓独立从距离零开始完整 dash，末尾裁至轮廓长度；空轮廓不绘制，不强制闭合开放轮廓。宽度零沿用 Canvas hairline。dash 须为有限正数，gap 与宽度须为有限非负数，这些调用前置条件由 const 构造断言。输入和形状应不可变，以供 CustomPainter 判断重绘；任一绘制输入变化均在同一内容子树重绘，不检查不透明插槽，也不自动认证自定义配方对比度。

<a id="reference-400-additions"></a>
## Reference 4.0.0 additions / 4.0.0 新增参数

Signatures and defaults are in the exported declarations (`lib/animal_island_ui.dart`); this section records the ownership and behavior that the declarations do not state. Reference colours that fail the contrast budgets are listed in [DESIGN](DESIGN.md#measured-color-differences) with the [owner decisions](DESIGN.md#owner-decisions-2026-11-18) that keep them; open items are in [pending decisions](DESIGN.md#pending-owner-decisions-400). Nothing here is acceptance.

- **Select `variant`:** `IslandSelectVariant.normal` (default) opens the panel centred 6px below the trigger, 6px above when below is short and above is larger, and aligned to the trigger edge on a side where the centred panel would cross the viewport. `game` is the former side popover. Both share the one AnchoredPanel owner, panel styling, width, focus and selection; only the placement differs. Passing `game` preserves the pre-4.0.0 behavior.
- **Format tokens:** `IslandDatePicker.format`, `IslandTimePicker.format`, `IslandTimeValue.format` and `IslandTime.weekdayFormat`/`dateFormat` share one formatter with the reference core tokens `YYYY YY M MM MMM MMMM D DD d dd ddd dddd H HH h hh a A m mm s ss SSS Z ZZ`; `[text]` renders literally and plugin tokens (`Q`, `Do`, `L`) are not expanded. `IslandTimeLocale` (`en`, `zhCn`) chooses month, weekday and meridiem names where `IslandTime` is given a `locale`; the pickers and `IslandTimeValue.format` use English. `IslandTimeValue` carries no date, so date tokens render the anchor 2000-01-01. Any unescaped token letter in a pattern is a token: write literal words as `[word]`. `IslandDatePicker.format` is nullable: null shows `YYYY-MM` in month mode and `YYYY-MM-DD` otherwise, and an explicit pattern, `YYYY-MM-DD` included, applies in every mode.
- **Ocean wave:** `IslandDivider(variant: oceanWave, animated:)`, `IslandProgress(wave:, animated:)` and `IslandUploadProgress(wave:, animated:)` share one decorative, semantics-free wave painter. It drifts only while visible (also inside ancestor scroll viewports), unmuted and with motion enabled; otherwise it keeps a static wave, and reduced motion settles phase zero. Progress also keeps it still at 0% and 100%.
- **Progress `color`:** a solid fill under the reference sheen, the same at 100%; `scene` takes precedence. The registered 2px same-hue edge belongs to the default gradient and scenes and is not drawn for a caller colour. Contrast of a caller colour against the track is the caller's responsibility.
- **Upload `progress`:** only uploading files show it; the percentage always comes from the file (NaN reads 0%). `bar` composes a named `IslandProgress` (below the name in a row, under the percentage in a picture card). `background` fills the item backing from the left behind its content as its own named semantics node, so preview and delete stay separately reachable; a picture card swaps its dark overlay for a pale mask. Finished and failed files keep their status icons. Rows are ordered name, size, status. `IslandUploadFile.size` is nullable: null means the size is unknown and no size is shown.
- **Time:** `variant` selects the clock card or the game HUD (clock, rule, month-day beside a weekday capsule, no card surface). The clock ink is `#836b4e`, the reference `#8b7355` deepened to 4.5:1 ([DESIGN](DESIGN.md#measured-color-differences)); the game HUD lightens it on dark hosts. Semantics keep one complete reading. `style` takes an `IslandTimeStyle` (`clockColor`, `weekdayColor`, `dateColor`, `separatorColor`, `capsuleColor`, `decoration`, `padding`, `fontFamily`, `capsuleFontSize`) for both variants: each non-null field replaces that role of the chosen variant and host brightness and a null field keeps the recipe; `decoration` replaces the card surface (the game HUD paints it only when given) and `capsuleFontSize` sizes the card capsule text or the game weekday. There is no theme-level Time style, and caller colours are caller-owned, not contrast-corrected.
- **Countdown:** `reminders` recolours digits, separators and bordered plate edges once the displayed (rounded-up) remaining time is at or below a threshold; the smallest matching threshold wins, empty is the default, `IslandCountdownReminder.defaults` is the reference 60s/10s pair. `shake` (`IslandCountdownShake`) runs a ticker owned by the Countdown only while active and moves only the digit group; null disables it and reduced motion removes it. `semanticLabel` names the timer for assistive technology and is announced with its value; digits, colons and separators default to `#836b4e`.
- **Loading `type`:** `snow` is the default. `circle` paints the night mask with an optional sailboat (`showBoat`); closing grows a transparent circle over `fadeDuration` that reveals the content, with no entry fade. The centred tip is removed first, and background input stays blocked until the surface is removed.
- **Cursor selection:** inside an arrow cursor the default text-selection highlight is the reference `#e9c46a` under a light theme and the same-hue `#654c01` under a dark theme, so dark-theme text inks reach 4.5:1 while the highlight itself is only 1.5–1.8:1 from the dark papers ([DESIGN](DESIGN.md#measured-color-differences)); a raindrop cursor restores the highlight in effect outside the outermost cursor, so the innermost cursor decides. Flutter keeps each text's own colour over the highlight.
- **Calendar:** `IslandCalendar(value:, onChanged:)` is controlled and `IslandCalendar.uncontrolled(initialValue:)` owns its selection (default today). The panel month is independent: a non-null `month` is controlled and only receives `onMonthChanged`; otherwise `initialMonth`, else the selected day, else today. Days are local midnight, months their first day, and event days are read from each `DateTime` own calendar fields (a UTC value lands on its UTC date). The grid is always 42 days from the Sunday on or before the 1st; one cell is the roving Tab stop. `IslandCalendarEvent` needs a stable `id` (bars keep their identity when entries are inserted or reordered); same-day entries share a date and a later `end` makes one bar per week. Two bar rows per week; further entries fold into `+N`. Event bars never take pointer input. `onCreateEvent` enables a primary-button mouse drag that reports one inclusive `DateTimeRange` on release inside the panel; a press and release on one day only selects, and a release outside the panel or a cancelled pointer commits nothing (the reference commits on cancel). Chrome text (today, the four arrows, weekday header, month title, day-cell names) comes from `IslandLocalizations`; event titles are caller text. The panel fills its width (750 when unbounded) unless `width` is given, and scales with that width / 750, clamped to 0.6–2; a `width` above the parent's maximum is limited to it, and a narrower panel sits at the start. An overflowing header shrinks the month chip and 今天 like the reference flex row, wrapping their text; it wraps its groups only below their summed min-content widths. A hovered day's digit outranks the today and neighbouring-month digit colours; only the selected digit outranks hover.
- **NoData:** stateless. `variant` (`normal`, `search`, `simple`) chooses the built-in artwork and the localized default title; a `title`, `description`, `icon` or `actions` slot replaces or extends it, and `showTitle`/`showIcon` hide parts. `size` is an `IslandSize` preset. `bordered` adds the dashed outline and fill. Wrapped `title` and `description` content is balanced: each slot is laid out at the narrowest width that keeps its line count (the description within 32 "0" advances), so a slot widget is laid out several times and must size itself from its constraints. The artwork is excluded from semantics and never recoloured; a custom `icon` is fitted into its square and takes the title ink unless it sets a colour. Actions keep their own focus and callbacks. The component forces no live region: wrap it in `Semantics` when its appearance must be announced. `IslandChart` shows it as its empty state and `IslandTable.empty` accepts it.
- **Chart:** `IslandChart(data:)` takes one `IslandChartData`, whose named constructor chooses the kind and its data shape. `column`, `bar`, `line`, `area`, `mount`, `mix` and `radar` take `IslandChartSeries` over `categories` (`column`/`bar` also `stacked`; `line`/`area`/`mount`/`mix` also `smooth`; `mix` reads each series' `IslandChartSeriesMode`; `radar` needs at least three categories). `scatter`, `bubble` and `time` take `IslandChartPointSeries` of `IslandChartPoint` (`size` is the bubble weight; `xFormatter` formats x). `candle` takes `IslandChartCandleSeries` of `IslandChartCandle`. `pie`, `ring`, `rose`, `funnel` and `word` take one `IslandChartSeries`, each value a legend item; `map` takes one series plus caller-supplied `IslandChartRegion` outlines matched by name (none are built in or fetched); `arcbar` and `gauge` take series on `min`..`max` (default 0..100). Treat the lists as immutable and pass a new `IslandChartData` to update: the scene is rebuilt only when the data object, palette, hidden legend set, plot size, `valueFormatter`, `showAxes`/`showLabels` or locale change, so pass a stable formatter. Invalid values (null, NaN, infinite, incomplete coordinates, non-positive bubble weights, inconsistent candles) are neither drawn nor counted but keep their index; zero is a reading.
  - **Time values:** `IslandChartPoint.time(DateTime, y:)` stores epoch milliseconds as `x`, so a UTC and a local value of one instant coincide. Axis labels default to local `HH:mm` and readings to `YYYY-MM-DD HH:mm:ss`; `xFormatter` overrides both. An `x` beyond ±8.64e15 ms is invalid data (the reference labels it "Invalid Date").
  - **Interaction:** the tooltip (`IslandChartTooltip`; `trigger` axis or item, `crosshair`, `showPercentage`, a `builder` receiving `IslandChartTooltipContext`) compares every visible series at the same category, timestamp or dimension; `tooltip: null` hides it. Hover or focus shows a reading; a click, Enter or Space activates it, which calls `onDataActivate(IslandChartDataEvent)` and, when `selectable`, locks the reading until it is activated again, an arrow key, Escape or a click on empty plot space. Legend entries (`legend`) toggle series or items and clear readings; `highlight` dims unrelated marks. There is one roving Tab stop on the plot; arrows cycle readings and Home/End jump, and keyboard focus draws an outline that pointer focus does not. The expandable data table lists every valid datum, hidden ones included.
  - **Empty and loading:** with no drawable data, all legends hidden or a map without outlines, the plot shows an `IslandNoData` (`empty` replaces only the plain no-data state); `loading` shows a busy status without plot or table. Both are live regions.
  - **Presentation:** the plot is at least 280 wide (640 when unbounded) and scrolls horizontally in narrower parents; `height` is at least 180; while the plot overflows it shows a thin horizontal scrollbar with a transparent track. The 查看数据（N） summary is a 12px `line-height: normal` line box (largest rounded ascent plus largest rounded descent of the fonts it uses), independent of the ambient text height. `colors` replaces the default series palette by series (item charts: item) index; point and series colours win. `valueFormatter` defaults to the reference zh-CN format in every locale (two decimals, grouping, 万/亿/万亿 from 10 000). `backgroundColor`, `borderColor` and caller colours are caller-owned and not contrast-checked. The dark chrome is this library's own mapping, as the reference has no dark theme. Reduced motion settles the fade and emphasis at once.
  - **Localization and semantics:** the chart is named by `semanticLabel`, else `title`, else `IslandLocalizations.chart`; each reading is a focusable button named by `IslandLocalizations.chartReading`. A `map` region without data is hit-tested inside its own outline, shows `IslandLocalizations.chartRegionNoData(name)` as hover text and is named by it; it is not a reading and takes no focus.
- **Localization of built-in copy:** every component reads its built-in text and names from `IslandLocalizations`, Chinese and English. With the delegate registered and a `zh` locale the text equals the reference; without the delegate, or in any other locale, it is English. String parameters that used to default to Chinese are nullable and null means the localized default: Select `label`/`placeholder`/`clearLabel` and `notFound` (Widget?), DatePicker and TimePicker `placeholder`/`label`, Drawer and Notification `closeLabel`, Rate and BackTop `semanticLabel`, Upload `label`. The same source supplies the picker footers and headers, the default Modal actions, the Form optional mark and validator-failure message, the Input clear name, the CodeBlock copy states, the Badge dot name, the Upload hint, button, action and status names, and the Chart default number units (万/亿/万亿 in Chinese, K/M/B/T otherwise). `IslandTime` keeps its own `locale` parameter. Application copy (titles, descriptions, event titles, series names) stays yours.
- **Scrollbar keys and focus:** the area is one focus stop. Arrow keys and Page Up / Page Down scroll by the framework's steps; Home and End reach the ends of the vertical axis, or of the horizontal one when it is the only axis, on every platform. The focus ring shows when focus arrives by keyboard or a key is used, and not after a pointer press.
- **Scrollbar:** `IslandScrollbar` sizes like a box: `width` and `height` fix the area, `maxWidth` and `maxHeight` limit it, and without them it follows the parent's width and the child's height. A thumb exists only while its axis overflows and then takes `thumbSize` out of the content on that side, so a child laid out at the full width becomes narrower by `thumbSize` when it starts to overflow. `padding` scrolls with the content; to draw a frame, wrap the area and pass the frame's inner spacing as `padding`. A frame with rounded corners that clips its child also clips the thumb ends. `thumbColor` replaces the resting colour only; the colour under the pointer stays the theme's. `verticalController` and `horizontalController` are borrowed and are the way to read or set the offsets. The area takes keyboard focus as one stop.
- **Reference 4.0.1:** `IslandSelect.uncontrolled(initialValue:)` owns its selection, updates itself on choose and clear and then calls the optional `onChanged`; a later `initialValue` is ignored. The default constructor stays controlled and is disabled without `onChanged`. Names that changed: a Calendar day cell starts with its visible day number (`IslandLocalizations.calendarDay`), the Pagination size button uses `perPageName`, and the built-in Upload trigger uses `uploadName` with its visible hint unless `label` is set. A Notification is a polite live region; on the Web it has the status role, or the alert role for an error, and a pressable one stays a live-region button.
- **Icons:** `IslandGlyph` has 936 values from naive-icons v1.17.0; `tool/import_icons.py` is the only way to change them ([MAINTENANCE](MAINTENANCE.md)). The 1.17.0 step adds 228 values, shows the new artwork of four (archery, skateboard, ski, snowboard) and removes `IslandGlyph.boxingGlove`, which upstream replaced with `boxing`; 42 roles in 23 of the added glyphs and the `rope` glyph keep upstream paint by owner decision (2026-11-25) and are not certified. The rest of this entry describes the 709 values of the 1.14.0 step. 56 of the earlier 163 are redrawn upstream and now show the 1.14.0 artwork. The importer maps the root ink to `currentColor` and settles element roles with the owner rules O1–O7 and one authored clip split ([MAINTENANCE](MAINTENANCE.md)); no role is held: the five red negation slashes move to `#E46C4F` (O6) and 15 roles keep upstream paint by owner decision (O7), and the outcomes are measured and accepted by the owner as a set, not glyph by glyph.

- **Select `variant`：**`IslandSelectVariant.normal`（默认）在触发器正下方居中 6px 展开；下方不足且上方更大时翻到上方；居中会越过视口一侧时改为与触发器该侧边缘对齐。`game` 为原侧边弹层。两者共用同一 AnchoredPanel 所有者、样式、宽度、焦点与选择行为，仅位置不同；传入 `game` 即保持 4.0.0 之前的行为。
- **格式令牌：**DatePicker/TimePicker 的 `format`、`IslandTimeValue.format`、Time 的 `weekdayFormat`/`dateFormat` 共用一个格式化器，支持参考核心令牌；`[文字]` 原样输出，插件令牌不展开。月份、星期、上下午名称由 `IslandTimeLocale`（`en`、`zhCn`）决定，仅 `IslandTime` 可传 `locale`。未转义的令牌字母一律按令牌处理，字面单词请写成 `[word]`。`IslandDatePicker.format` 可为空：空值在月份模式显示 `YYYY-MM`，其他模式显示 `YYYY-MM-DD`；显式传入的格式（含 `YYYY-MM-DD`）在所有模式下生效。
- **海浪：**Divider `oceanWave`、Progress `wave` 与 Upload 进度 `wave` 共用同一装饰性、无语义的海浪绘制，仅在可见、未静音且允许动画时漂移，否则保持静态；减少动态时停在相位零；Progress 在 0% 与 100% 也静止。
- **Progress `color`：**纯色填充叠加参考光泽，100% 时不变；`scene` 优先。登记的 2px 同色相边只用于默认渐变和场景，调用方颜色不绘制；调用方颜色与轨道的对比度由调用方负责。
- **Upload `progress`：**仅上传中的文件显示，百分比始终来自文件（NaN 读作 0%）。`bar` 为带名称的独立 Progress；`background` 从左填充条目底板，拥有独立语义节点，预览与删除仍可单独到达；图片卡片以浅色遮罩取代深色遮罩。完成与失败文件保留状态图标；行内顺序为名称、大小、状态。`IslandUploadFile.size` 可为空：空值表示大小未知，不显示大小。
- **Time / Countdown / Loading：**Time 提供时钟卡片与游戏 HUD 两种布局，时钟色为 `#836b4e`（参考 `#8b7355` 加深至 4.5:1，见[设计文档](DESIGN.md#measured-color-differences)），游戏 HUD 在深色宿主上提亮；`style` 传入 `IslandTimeStyle`（`clockColor`、`weekdayColor`、`dateColor`、`separatorColor`、`capsuleColor`、`decoration`、`padding`、`fontFamily`、`capsuleFontSize`），两种布局通用：非空字段替换所选布局与宿主亮度下对应角色，空字段沿用默认；`decoration` 取代卡片表面（游戏 HUD 仅在传入时绘制），`capsuleFontSize` 为卡片胶囊文字或游戏星期的字号；无主题级 Time 样式，调用方颜色由调用方负责，不做对比度修正；Countdown 的 `reminders` 按向上取整后的剩余时间改色，`shake` 仅晃动数字组，空值关闭、减少动态移除；`semanticLabel` 为计时器命名并与当前值一同播报，数字、冒号与分隔符默认 `#836b4e`；Loading `circle` 以夜色遮罩加帆船呈现，关闭时透明圆扩张揭示内容，居中提示先于圆消失，揭示期间仍拦截背景输入。
- **Cursor 选区色：**箭头光标内默认文本选区在浅色主题下为参考 `#e9c46a`，深色主题下为同色相的 `#654c01`（深色文字达到 4.5:1，高亮与深色纸面仅差约 1.5–1.8:1，见[设计文档](DESIGN.md#measured-color-differences)）；雨滴光标恢复最外层光标之外的选区色，最内层光标决定结果；Flutter 保留各文本自身颜色。
- **Calendar：**`IslandCalendar(value:, onChanged:)` 为受控，`IslandCalendar.uncontrolled(initialValue:)` 自管选中日（默认今天）。面板月份独立：`month` 非空即受控，仅收到 `onMonthChanged`；否则取 `initialMonth`、选中日所在月、今天。日期为本地零点，月份为当月 1 日，日程日期按各 `DateTime` 自身的日历字段读取（UTC 值落在其 UTC 日期）。网格恒为从 1 日所在周周日起的 42 天，仅一个单元格是 Tab 停靠点。`IslandCalendarEvent` 须有稳定 `id`（插入或重排时日程条保持身份）；同日日程共用日期，`end` 更晚则每周一条横跨条。每周两行，其余折叠为 `+N`；日程条不接收指针。`onCreateEvent` 启用主键鼠标拖拽，在面板内松开时报告一个含首尾日的 `DateTimeRange`；同一天按下松开仅选中，在面板外松开或指针被取消不创建（参考在取消时创建）。界面文案（今天、四个箭头、星期、月份标题、日期单元格名称）取自 `IslandLocalizations`，日程标题归调用方。未传 `width` 时面板铺满宽度（无界时 750），按该宽度/750 缩放并限制在 0.6–2；`width` 超过父级最大宽度时取父级最大宽度，更窄的面板靠起始侧。仅当头部放不下时才换行。悬停日期的数字颜色优先于今天与相邻月份的数字颜色，仅选中数字优先于悬停。
- **NoData：**无状态。`variant`（`normal`、`search`、`simple`）决定内置插图与本地化默认标题；`title`、`description`、`icon`、`actions` 可替换或补充，`showTitle`/`showIcon` 隐藏相应部分。`size` 为 `IslandSize` 预设；`bordered` 增加虚线轮廓与底色。换行的 `title` 与 `description` 会平衡换行：各自取保持行数不变的最窄宽度（说明不超过 32 个 “0” 的宽度），因此插槽内容会被多次布局，须按约束确定自身尺寸。插图排除在语义之外且不重新着色；自定义 `icon` 缩放进方形区域，除非自带颜色否则用标题墨色。操作保留各自的焦点与回调。组件不强制实时区域，需要播报时由宿主包 `Semantics`。`IslandChart` 以它作空状态，`IslandTable.empty` 可传入。
- **Chart：**`IslandChart(data:)` 接收一个 `IslandChartData`，其具名构造函数决定图表种类与数据形状。`column`、`bar`、`line`、`area`、`mount`、`mix`、`radar` 接收 `IslandChartSeries` 与 `categories`（`column`/`bar` 另有 `stacked`；`line`/`area`/`mount`/`mix` 另有 `smooth`；`mix` 读取各系列的 `IslandChartSeriesMode`；`radar` 至少三个维度）。`scatter`、`bubble`、`time` 接收由 `IslandChartPoint` 组成的 `IslandChartPointSeries`（`size` 为气泡权重，`xFormatter` 格式化 x）。`candle` 接收由 `IslandChartCandle` 组成的 `IslandChartCandleSeries`。`pie`、`ring`、`rose`、`funnel`、`word` 接收一个 `IslandChartSeries`，每个值是一个图例项；`map` 接收一个系列和调用方提供、按名称匹配的 `IslandChartRegion` 轮廓（不内置也不下载）；`arcbar`、`gauge` 的系列取值范围为 `min`..`max`（默认 0..100）。列表按不可变处理，更新时传入新的 `IslandChartData`：仅当数据对象、调色板、隐藏图例集合、绘图尺寸、`valueFormatter`、`showAxes`/`showLabels` 或语言变化时才重建场景，请传稳定的格式化函数。无效值（null、NaN、无穷、坐标不完整、非正气泡权重、不一致的蜡烛）不绘制也不计数但保留索引，0 是有效读数。
  - **时间值：**`IslandChartPoint.time(DateTime, y:)` 把毫秒时间戳存入 `x`，同一时刻的 UTC 与本地值位置相同。坐标轴默认显示本地 `HH:mm`，读数默认 `YYYY-MM-DD HH:mm:ss`，`xFormatter` 可替换二者。`x` 超出 ±8.64e15 毫秒视为无效数据（参考显示 “Invalid Date”）。
  - **交互：**提示框（`IslandChartTooltip`：`trigger` 为 axis 或 item，`crosshair`，`showPercentage`，`builder` 接收 `IslandChartTooltipContext`）在同一类别、时间或维度上比较全部可见系列；`tooltip: null` 隐藏。悬停或聚焦显示读数；点击、Enter 或 Space 激活读数并调用 `onDataActivate(IslandChartDataEvent)`，`selectable` 时锁定该读数，直到再次激活、方向键、Esc 或点击空白绘图区。图例（`legend`）切换系列或项目并清除读数；`highlight` 弱化无关标记。绘图区只有一个 Tab 停靠点，方向键循环读数，Home/End 跳转；键盘焦点绘制轮廓，指针焦点不绘制。可展开的数据表列出每条有效数据，含已隐藏的。
  - **空与加载：**无可绘数据、图例全隐藏或地图缺少轮廓时显示 `IslandNoData`（`empty` 只替换普通无数据状态）；`loading` 显示忙碌状态，不含绘图与数据表；二者均为实时区域。
  - **呈现：**绘图区宽度至少 280（无界时 640），在更窄的父级中横向滚动，溢出时显示透明轨道的细横向滚动条；`height` 至少 180。`colors` 按系列（项目图表按项目）索引替换默认调色板，点与系列自带颜色优先。`valueFormatter` 在所有语言下默认沿用参考的 zh-CN 格式（两位小数、分组、10 000 起用万/亿/万亿）。`backgroundColor`、`borderColor` 与调用方颜色由调用方负责，不做对比度检查。深色外观是本库自有映射，参考没有深色主题。减少动态时淡入与强调立即结算。
  - **本地化与语义：**图表名称取 `semanticLabel`，否则 `title`，否则 `IslandLocalizations.chart`；每个读数是由 `IslandLocalizations.chartReading` 命名的可聚焦按钮。`map` 中无数据的区域仅在自身轮廓内响应指针，悬停显示并以 `IslandLocalizations.chartRegionNoData(name)` 命名；它不是读数，不获得焦点。
- **内置文案的本地化：**所有组件的内置文字与名称均取自 `IslandLocalizations`（中文、英文）。注册该 delegate 且为 `zh` 时文字与参考一致；未注册或其他语言则为英文。原先默认中文的字符串参数改为可空，null 表示本地化默认值：Select 的 `label`/`placeholder`/`clearLabel` 与 `notFound`（Widget?），DatePicker、TimePicker 的 `placeholder`/`label`，Drawer、Notification 的 `closeLabel`，Rate、BackTop 的 `semanticLabel`，Upload 的 `label`。选择器页脚与标题、Modal 默认按钮、Form 选填标记与校验异常提示、Input 清除名称、CodeBlock 复制状态、Badge 圆点名称、Upload 提示/按钮/操作/状态名称以及 Chart 默认数字单位（中文 万/亿/万亿，其他 K/M/B/T）同源。`IslandTime` 仍使用自身的 `locale` 参数。应用文案（标题、说明、日程标题、系列名）仍归调用方。
- **Scrollbar 键盘与焦点：**整个区域是一个焦点停靠点。方向键与 Page Up / Page Down 按框架步长滚动；Home 与 End 在所有平台上到达纵轴两端（仅横向时为横轴两端）。焦点环在键盘聚焦或使用按键后显示，指针按下后不显示。
- **Scrollbar：**`IslandScrollbar` 按盒子方式确定尺寸：`width`、`height` 固定区域，`maxWidth`、`maxHeight` 限制区域，都不传时宽度跟随父级、高度取内容高度。某条轴溢出时才有滑块，并在该侧从内容中占用 `thumbSize`，因此按满宽布局的内容在开始溢出时会变窄 `thumbSize`。`padding` 随内容滚动；需要外框时在外层包裹，并把外框内边距作为 `padding` 传入。带圆角且裁剪子级的外框也会裁掉滑块两端。`thumbColor` 只替换静止颜色，指针悬停时仍用主题颜色。`verticalController` 与 `horizontalController` 为借用，偏移量经它们读写。整个区域是一个键盘焦点停靠点。
- **参考 4.0.1：**`IslandSelect.uncontrolled(initialValue:)` 自行持有选中值，选择与清除时先更新自身，再调用可选的 `onChanged`；之后传入的 `initialValue` 不再生效。默认构造函数仍为受控，未提供 `onChanged` 时禁用。名称变化：Calendar 日期单元以可见日号开头（`IslandLocalizations.calendarDay`），Pagination 每页条数按钮使用 `perPageName`，内置 Upload 触发器在未设置 `label` 时使用带可见提示的 `uploadName`。Notification 为礼貌播报的 live region；在 Web 上为 status 角色，错误为 alert 角色，可点击的通知仍是带 live region 的按钮。
- **图标：**`IslandGlyph` 共 936 个，来自 naive-icons v1.17.0，仅能通过 `tool/import_icons.py` 修改（见[维护说明](MAINTENANCE.md)）。1.17.0 这一步新增 228 个，四个图标（archery、skateboard、ski、snowboard）改用新图形，并移除 `IslandGlyph.boxingGlove`（上游以 `boxing` 取代）；新增图标中 23 个共 42 项角色及 `rope` 图标按所有者决定（2026-11-25）保留上游配色，未认证。本条其余内容描述 1.14.0 这一步的 709 个。原 163 个中有 56 个已被上游重绘，现为 1.14.0 的图形。导入把根墨色映射为 `currentColor`，并以所有者规则 O1–O7 与一处自有裁切分段确定元素角色（见[维护说明](MAINTENANCE.md)）；没有搁置角色：五条红色否定斜线改为 `#E46C4F`（O6），15 项角色按所有者决定保留上游配色（O7），结果仅为实测，未做目视审查。
