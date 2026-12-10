# UI Guidelines: Dinner Dash

Read this before touching any view, partial, email template or style. It is binding. The design system it describes lives in code: tokens and component classes in `app/assets/tailwind/application.css`, icons and badges in `app/helpers/ui_helper.rb`, and shared partials in `app/views/shared/`. Reuse them. Do not invent a parallel style.

The look in one line: **a printed bistro menu card**. Warm paper background, deep forest green for brand surfaces, tomato red for the one main action, a serif face for headings, and calm sans serif for everything else.

---

## 1. What we do NOT want (the "AI look")

- Purple, indigo, violet or blue gradients. Any gradient backgrounds, gradient text, glows, glassmorphism, backdrop blur or blurred blobs.
- A hero with a giant headline plus two buttons. Rows of three identical icon "feature" cards ("Fast", "Fresh", "Easy").
- Everything centered. Huge empty bands. Cards inside cards inside cards. Heavy shadows on every card.
- Emojis in the UI or copy. An icon next to every heading.
- Marketing fluff: "Elevate your dining experience", "Seamless", "Delightful", "Unlock".
- Bouncing, parallax, entrance animations on page content, long transitions.
- Fake testimonials, fake stats, lorem ipsum.
- Random hex values or one-off colors in views. Use the tokens.

---

## 2. Tokens (`@theme` in `app/assets/tailwind/application.css`)

### 2.1 Colors

| Token | Value | Use |
|---|---|---|
| `bg` / `cream` | `#F6F1E8` | Page background (warm paper). `cream` is the same value, used for text on forest |
| `surface` | `#FFFFFF` | Cards, forms, tables, dropdowns, toasts |
| `sunken` | `#EFE7DA` | Image placeholders, table header tint, hover fill for ghost buttons, neutral badges |
| `ink` | `#1E1A16` | Main text. Also dark buttons and active filter chips |
| `muted` | `#6A6158` | Secondary and helper text (AA on `bg`, `surface` and `sunken`) |
| `line` | `#E3D9C9` | Borders and dividers |
| `primary` | `#B8432F` | Tomato red. The single main action on a screen, links, eyebrows, prices on the item page |
| `primary-hover` | `#9C3624` | Hover and pressed state of `primary`. Text on `primary-soft` |
| `primary-soft` | `#F7E2DA` | Soft highlight background |
| `forest` | `#1F3A2E` | Brand surfaces: menu banner, footer, admin sidebar, avatar circles |
| `forest-hover` | `#2B4C3D` | Hover on forest surfaces |
| `blush` | `#EFB9A6` | Accent text and focus ring on forest backgrounds only |
| `success` / `success-soft` | `#276B43` / `#E2F0E6` | Available, active, success toasts |
| `warning` / `warning-soft` | `#94600F` / `#FBEFD6` | Unavailable, needs attention |
| `danger` / `danger-soft` | `#B3261E` / `#FBE6E4` | Errors and destructive actions |

Rules:

- Body text must meet WCAG AA (4.5:1). Every pair above was checked. If you add a token, check it too.
- Opacity modifiers on tokens are fine (`text-cream/75`, `border-danger/30`). New hex values are not.
- `primary` marks the one most important action per screen. Header "Sign up" and filters use `btn-dark`, not primary.
- Forest is for brand surfaces, not for buttons inside content.
- No dark mode.

### 2.2 Typography

- `font-sans` (system stack) for all UI text. `font-display` (system serif: Iowan Old Style, Palatino Linotype, Palatino, Georgia) for page titles, section titles, item names, the wordmark and empty-state messages. No web fonts and no extra requests.
- Scale:
  - Menu banner h1: `text-4xl md:text-5xl` serif. This is the only text that big.
  - Page title (h1): `.page-title` (serif, `text-3xl md:text-4xl`).
  - Section title (h2): `.section-title` (serif, `text-xl md:text-2xl`). Card section headings in forms: serif `text-lg`.
  - Item name on a card: serif `text-lg` semibold. Price: `text-base` semibold, `tabular-nums`.
  - Body `text-base`, secondary `text-sm`, badges and meta `text-xs`.
- Eyebrow labels (`.eyebrow`): tiny uppercase, letter spaced, `primary`. Use at most one per screen, above a title.
- Numbers that line up (prices, counts, page numbers) use `tabular-nums`.
- Sentence case everywhere. Uppercase only through `.eyebrow`, table headers and the "Admin" tag.

### 2.3 Shape, spacing, elevation

- Container: `max-w-6xl`, padding `px-4 md:px-6`. Page vertical rhythm: `py-8 md:py-12`. Gaps between blocks: `space-y-6` to `space-y-8`.
- Radius: `rounded-lg` (8px) for buttons and fields, `rounded-xl` (12px) for cards, tables, toasts and dropdowns, `rounded-2xl` only for the large photo on the item page, `rounded-full` only for chips, badges, avatars, the cart pill and the card "Add" button.
- Elevation: borders first. Shadows only on things that float: dropdowns and the mobile nav (`shadow-lg shadow-ink/5`), toasts (`shadow-lg shadow-ink/10`) and the auth card (`shadow-sm shadow-ink/5`). Regular cards have no shadow.

---

## 3. Component classes (use these, do not rebuild them)

Defined in `@layer components`. Add utilities next to them for one-off tweaks, for example `class="btn btn-primary w-full"`.

| Class | What it is |
|---|---|
| `btn` + `btn-primary` | Tomato main action. One per screen |
| `btn` + `btn-dark` | Strong secondary (Search, Filter, Sign up) |
| `btn` + `btn-secondary` | Bordered white button (Edit, Clear filters, pagination) |
| `btn` + `btn-ghost` | Text-like button (Cancel, Log out) |
| `btn` + `btn-danger` | Outlined destructive action (Retire, Delete). Always with `data-turbo-confirm` and `data-confirm-button` |
| `btn-sm` / `btn-lg` | Table row actions / form submit buttons on auth pages and the item page |
| `link` | Inline text link with a soft underline |
| `label`, `hint`, `field`, `field-error` | Form label, helper text, input/select/textarea, error state |
| `checkbox` | Checkbox using `accent-primary` |
| `card` | White surface with border and `rounded-xl` |
| `page-title`, `section-title`, `eyebrow` | Headings (see 2.2) |
| `badge` + `badge-success/warning/primary/neutral/solid` | Status pill with a dot. Always has a text label |
| `chip` | Filter chip: a `label` wrapping an `sr-only` radio. Checked = ink background |
| `table` | Admin data table. Put it inside `card overflow-hidden` > `overflow-x-auto` |
| `focus-ring` | Visible focus ring for custom links and buttons that do not use `btn` |

### Helpers (`UiHelper`, `AdminHelper`)

- `icon(:name, classes: "size-5")`: inline SVG from `ICON_PATHS` (outline, 24px grid, 1.5 stroke, `currentColor`, `aria-hidden`). Add new icons to that hash; do not paste raw SVG into views. Always pair an icon with visible text or an `aria-label`.
- `brand_mark(classes:)`: the logo, a tomato plate seen from above. Header, footer, auth card, admin sidebar.
- `status_badge(label, tone)` and `item_status_badge(item)`: the only way to show a status. Order statuses (feature 08+) should add a tone map like `ITEM_STATUS_TONES`: Ordered = warning, Preparing = primary, Completed = success, Cancelled = neutral.
- `admin_nav_link(label, path, icon_name:, section:)`: sidebar link with `aria-current` handling.
- `format_price(cents)`: every price.

### Shared partials (`app/views/shared/`)

- `_header`, `_footer`, `_flash`: layout pieces.
- `_page_header` (`title:`, `description:`, `action:`, `back_path:`, `back_label:`): the h1 block of admin and app pages, with an optional back link and one action on the right.
- `_empty_state` (`message:`, `hint:`, `action:`): dashed box, serif message, one action.
- `_pagination` (`pagy:`, `label:`): Previous / Page X of Y / Next.
- `_error_summary` (`errors:`): top-of-form box, only when a form has more than 3 errors.
- `_model_field_errors`: field-level errors for admin forms. Devise views use `devise/shared/_field_errors`.
- `_auth_card` (`title:`, `subtitle:`): used as a partial layout (`render layout: "shared/auth_card", locals: {...} do ... end`) for log in, sign up, password and account pages.

---

## 4. Layout

### 4.1 Storefront (`layouts/application`)

- **Header**: sticky, `bg` background, bottom border, 64px tall. Left: brand mark + serif wordmark. Then nav links (Menu, Admin for admins). Right: account area, then the cart pill (bag icon, "Cart", count bubble). Logged out: "Log in" (text) and "Sign up" (`btn-dark`). Logged in: avatar circle with initial and first name; dropdown shows name and email, "Account settings", "Log out".
- **Mobile**: header shows brand, cart pill and a menu button (bars icon). The nav opens as a full-width panel under the header. Do not duplicate nav links or the Log out button for mobile; the same elements reflow.
- **Banner slot**: a page may `content_for :banner` to render a full-width forest band above the content container (inside `main`). Only the menu page uses it. Keep it compact: eyebrow, h1, one sentence. No buttons in the banner.
- **Footer**: forest band with the brand mark, name, one line of text and the copyright line. No link farms.
- A "Skip to content" link is the first focusable element in both layouts.

### 4.2 Admin (`layouts/admin`)

- Left sidebar in forest, 256px, sticky on desktop: brand + "Admin" tag, a "Manage" label, nav links with icons, "View storefront" pinned to the bottom. Links not built yet show greyed out with a "soon" pill.
- Top bar: white, avatar, admin name, "Log out" ghost button.
- Content: `max-w-6xl`. A page with a wide data table (the orders list) sets `content_for :full_width, true` to use the whole width instead. Every page starts with `shared/_page_header`. Lists are tables; forms are cards.
- Admin forms with many fields use a 3-column grid on large screens: main details card spanning 2 columns, side cards (Photo, Availability) in the third. Submit and Cancel go below, left aligned.

### 4.3 Responsive

Design for 360px first. Grids: 1 column on mobile, 2 at `sm`, 3 at `lg`, 4 at `xl` for menu cards. Filter chips scroll horizontally on mobile and wrap on desktop. Tables scroll inside their own container.

---

## 5. Page patterns

- **Menu**: forest banner, then the filter form (search field with icon joined to a dark "Search" button, "Sort by" select, category chips), then the results frame: a heading row (category name or "All dishes", category description, item count) above the card grid and pagination.
- **Item card** (`items/_card`): 4:3 photo on `sunken` (slight zoom on hover), "Sold out" `badge-solid` floating top-left, serif name, 2-line muted description, price and a round "Add" button at the bottom. Image and name both link to the item; the image link is hidden from keyboard and screen readers because it repeats the name.
- **No photo**: `sunken` block with the item's first letter in large serif. No stock art.
- **Sold out**: photo at 60% opacity and greyscale, badge, disabled Add button.
- **Item page**: breadcrumb with chevrons; two columns with the large photo left and category eyebrow, serif h1, price in `primary`, description and an order card (quantity + "Add to cart" `btn-primary btn-lg`) right; "More from <category>" grid below a divider.
- **Auth pages**: a centered `max-w-md` card with the brand mark, serif title, subtitle, form, and the secondary link below a divider.
- **Empty states**: `shared/_empty_state`. One sentence, optional hint, one action.

---

## 6. Interaction and feedback

- Turbo for everything that can avoid a full reload: menu search and filters (Turbo Frame), and later cart actions and admin status changes.
- Menu search: 300ms debounce, URL stays in sync, back button works.
- Toasts (`shared/_flash`): float top right (top center on mobile) under the header, white card with a success or alert icon and a close button. Notices dismiss after 5 seconds; errors stay. A 200ms fade-in is the only entrance animation in the app.
- Destructive actions use `btn-danger` and a plain-sentence `data-turbo-confirm`. It opens the app's confirm dialog (`shared/_confirm_dialog`), never the browser alert. Name its button with `data-confirm-button` ("Cancel order", "Delete category"); the default is "Confirm".
- Buttons that submit forms set `data-turbo-submits-with` ("Saving...").
- Motion: 150ms color transitions, 300ms image zoom on card hover. `prefers-reduced-motion` turns all of it off (handled globally in the CSS).
- Future cart (feature 06): the header count bubble updates, a toast says "Added to cart.", and a sticky bottom bar on mobile shows "View cart (3) - $24.00".

---

## 7. Forms

- Label above the field, always visible. A search field with an icon may use an `sr-only` label plus a placeholder.
- `hint` under the label for rules ("Use 8 to 128 characters.").
- Errors: `field-error` on the input, red text under it, linked with `aria-describedby` (use `token_list` to join several ids). `shared/_error_summary` only when there are more than 3 errors.
- Correct input types, `autocomplete`, `inputmode`. Keep values after a failed submit. Max two columns.
- Primary submit at the bottom left, Cancel (`btn-ghost`) next to it.

---

## 8. Copywriting

- Plain, short, human. Say what happened and what to do next. "Added to cart.", "That email is already registered. Try logging in."
- Not: "Oops! Something went wrong!", "Success!!!", "Get ready to feast!"
- Same words everywhere: cart, order, item, menu. Prices always via `format_price`.

---

## 9. Accessibility (required)

- Semantic landmarks, one `h1` per page (inside `main`), headings in order. Menu cards use `h3` under the results `h2`.
- All images have `alt` (item name). A thumbnail next to the visible name uses `alt=""`. Icons are `aria-hidden`.
- Visible focus everywhere: `btn` and `focus-ring` handle it; on forest backgrounds use `ring-blush`.
- Dropdowns and the mobile nav close on Escape; toggles keep `aria-expanded` in sync.
- Never use color alone: badges carry text, errors carry text.

---

## 10. Emails and static pages

- Emails: inline CSS, `bg` outer background, white 600px card with `line` border and 12px radius, tomato eyebrow, serif heading, one tomato button. Always include a plain text version.
- `public/404.html`, `422.html`, `500.html` share one inline-styled template: brand mark, "Error NNN" eyebrow, serif heading, one sentence, forest "Go to the home page" button. Change all three together.

---

## 11. UI checklist (run before calling any UI feature done)

- [ ] Uses tokens, component classes, `icon` and shared partials. No new hex values, no copied long class strings.
- [ ] Looks right at 360px, 768px and 1280px.
- [ ] Keyboard-only walk-through works; focus always visible.
- [ ] Forms show field errors and keep values.
- [ ] Empty, loading and error states exist where relevant.
- [ ] Destructive actions have a confirm step.
- [ ] Copy is short and plain; same words for same things.
- [ ] Images have fixed aspect ratios (no layout shift).
- [ ] Unique `<title>` and one `h1` inside `main`.
- [ ] Checked against section 1.
