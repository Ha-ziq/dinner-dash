# UI Guidelines: Dinner Dash

Read this before touching any view, partial, email template or style. It is binding.

The goal: a clean, calm, fast, easy to use restaurant ordering site. It should look like a real small business site made by a careful designer, not like a generated template.

---

## 1. What we do NOT want (the "AI look")

Do not do any of these:

- Purple, indigo, violet or blue-to-purple gradients. Any gradient backgrounds, gradient text, glows, glassmorphism or blurred blobs.
- Giant hero headings, huge font sizes, or a hero section with a big headline plus two buttons.
- A row of three identical feature cards with icons ("Fast", "Fresh", "Easy").
- Everything centered. Big empty padding everywhere. Oversized rounded corners (no `rounded-2xl`, `rounded-3xl`, pill shaped cards).
- Heavy drop shadows on every card. Cards inside cards inside cards.
- Emojis in the UI or in copy. Decorative icons next to every heading.
- Marketing fluff copy: "Elevate your dining experience", "Seamless", "Delightful", "Unlock", "Welcome to the future of...".
- Entrance animations, bouncing, parallax, long transitions.
- Fake stock testimonials, fake stats, lorem ipsum.

---

## 2. Design direction

Warm, simple, food friendly, practical. Think a good local restaurant website: clear menu, clear prices, easy cart.

- Content first. The menu and the prices are the design.
- Use borders and spacing to separate things, not shadows.
- Be consistent. The same thing always looks the same.

### 2.1 Color tokens

Define these once as theme tokens (in the Tailwind theme of the installed version) and use only the tokens. No random hex values in views.

| Token | Value | Use |
|---|---|---|
| `bg` | `#FAF7F2` | page background (warm off white) |
| `surface` | `#FFFFFF` | cards, forms, tables |
| `ink` | `#1F1B16` | main text |
| `muted` | `#6B645B` | secondary text, helper text |
| `line` | `#E6DFD3` | borders, dividers |
| `primary` | `#B8432F` | main buttons, links, active states (brick red) |
| `primary-hover` | `#9C3624` | hover and pressed |
| `primary-soft` | `#F6E4DF` | subtle highlight backgrounds |
| `olive` | `#5C6B3A` | secondary accent (positive, "available") |
| `success` | `#2F7D4F` | success text and badges |
| `warning` | `#B7791F` | warning text and badges |
| `danger` | `#B3261E` | errors, destructive actions |

Rules:

- Text on `bg` or `surface` must meet WCAG AA contrast (4.5:1 for body text). Check `muted` usage on small text.
- `primary` is for the single most important action on a screen. Do not make every button primary.
- No dark mode in this project.

### 2.2 Typography

- Font: the system font stack for everything (`ui-sans-serif, system-ui, -apple-system, "Segoe UI", Roboto, sans-serif`). No Google Fonts, no extra requests.
- Sizes are small and calm:
  - Body: 16px (`text-base`). Secondary text: 14px (`text-sm`).
  - Page title (h1): 24px to 28px (`text-2xl`), semibold. Never bigger.
  - Section title (h2): 18px to 20px, semibold.
  - Item name on a card: 16px, medium. Price: 16px, semibold.
- Line height comfortable (1.5 for body). Max line length about 70 characters for paragraphs.
- Sentence case everywhere ("Add to cart", not "Add To Cart" or "ADD TO CART"). No all caps except tiny badges if needed.

### 2.3 Spacing, shape, elevation

- Spacing follows a 4px scale. Page container: `max-w-6xl`, horizontal padding 16px on mobile and 24px on desktop.
- Radius: 6px to 8px (`rounded-md` or `rounded-lg`). Badges may use `rounded` or full pill only for small status badges.
- Elevation: borders (`border border-line`) by default. At most a very light shadow (`shadow-sm`) on dropdowns and toasts. No shadows on regular cards.
- Page structure: left aligned content, clear hierarchy, normal whitespace. Do not pad sections with huge empty bands.

---

## 3. Layout and navigation

- **Header** (sticky, white surface, bottom border): restaurant name at left (text, semibold, not a giant logo), menu link, search (on menu page), cart link with count badge, and account area at right. Logged out: "Log in" (text link) and "Sign up" (small primary button). Logged in: account dropdown with "My orders", "Account settings", and "Log out". Admin users also see "Admin".
- **Footer**: small, simple: restaurant name, one line of text. No link farms.
- **Admin layout**: separate layout with a left sidebar (Dashboard, Orders, Items, Categories, View storefront), compact top bar showing the admin name. Denser than the storefront: smaller paddings, tables.
- **Mobile first**. Design for 360px width first, then enlarge. On mobile: header collapses to name, cart and a menu button; a sticky bottom bar shows "View cart (3) - $24.00" when the cart has items.
- Breakpoints: 1 column on mobile, 2 on small tablets, 3 on desktop, 4 only on wide screens for menu grids.

---

## 4. Components

### Buttons
- Height 40px (44px minimum tap target on mobile). Radius 6px. Medium weight, 14px or 16px text. Sentence case.
- Primary: `primary` background, white text. Secondary: white background, `line` border, `ink` text. Danger: used only for destructive actions, outline style by default, filled only inside a confirm step.
- Hover and focus: a clear color change and a visible focus ring (2px `primary` ring with offset). Transition 150ms on color only.
- Disabled: lower opacity and `cursor-not-allowed`, plus a reason in text where it is not obvious.
- Forms submit with `data-turbo-submits-with="Saving..."` style text so the button shows progress and cannot be double clicked.

### Forms
- Label above the field, always visible (no placeholder only labels). Helper text in `muted` under the field.
- Errors: red text under the field with the field border in `danger`. A short summary at the top of the form only if there are more than 3 errors.
- Correct input types, `autocomplete` values, `inputmode` for phone and numbers. Keep values after a failed submit.
- Group related fields. Max two columns on desktop, one on mobile.
- Primary action at the bottom left, secondary (Cancel) next to it.

### Cards (item cards on the menu)
- Image on top with a fixed 4:3 ratio, `object-cover`. Name, two line description (clamped, `muted`), price, and an "Add" button, all left aligned.
- Whole card is not a giant button. The name and image link to the detail page. The Add button is separate.
- "Sold out" items: image slightly faded, a small "Sold out" badge, disabled button.
- No image: a neutral `line` colored block with the item's first letter. No stock art, no emoji.

### Badges (order status)
Small, 12px to 14px text, rounded, colored text on soft background:
- Ordered: `warning` text on soft warning background
- Preparing: `primary` text on `primary-soft`
- Completed: `success` text on soft success background
- Cancelled: `muted` text on `line` background

### Tables (admin)
- Dense rows (44px to 48px), header row in `muted` small text with bottom border, row hover highlight, no zebra stripes. Actions right aligned. On mobile the table scrolls horizontally inside its own container or turns into stacked rows.

### Flash messages (toasts)
- Appear top right (top center on mobile), 360px max width, with a short message. Success and notices dismiss themselves after 5 seconds (Stimulus). Errors stay until dismissed. Use `role="status"` or `aria-live="polite"`.

### Empty states
- One short sentence and one clear action. Example: "Your cart is empty." with a "Browse the menu" button. No illustrations.

### Icons
- Inline SVG, one set only (Heroicons outline, 20px or 24px), `currentColor`. Used sparingly: cart, search, user, close, plus, minus, trash, check. Always paired with a text label or an `aria-label`.

---

## 5. Interaction and feedback

- Use Turbo so the page does not fully reload for: add to cart, change quantity, remove from cart, admin status changes, search and filter on the menu.
- Add to cart: the cart count in the header updates immediately and a toast says "Added to cart".
- Quantity stepper: minus and plus buttons with a number between. Updates after a short pause (about 400ms) and the line total and summary refresh.
- Menu search: updates results as the user types (300ms debounce), keeps the URL in sync so results can be shared and the back button works.
- Destructive actions (cancel order, retire item, remove from cart if it empties the cart) use a clear confirm step (`data-turbo-confirm` with a plain sentence).
- Loading: buttons show progress text. Do not add spinners everywhere or skeleton screens.
- Motion: only 150ms color and opacity transitions on hover and focus. No entrance animations.

---

## 6. Copywriting

- Plain, short, human. Say what happened and what to do next.
- Good: "Added to cart.", "That email is already registered. Try logging in.", "Your order is placed. We sent a confirmation to you@example.com."
- Bad: "Oops! Something went wrong!", "Success!!!", "Get ready to feast!"
- Use the same words everywhere for the same thing (cart, order, item, menu). Do not mix "basket" and "cart".
- Prices always show two decimals and the currency symbol from config.

---

## 7. Accessibility (required)

- Semantic HTML: `header`, `nav`, `main`, `footer`, real `button` and `a` elements, one `h1` per page, headings in order.
- All images have `alt` text (item name). Decorative icons use `aria-hidden="true"`.
- All controls reachable and usable with the keyboard, visible focus ring, logical tab order. Dropdowns close with Escape.
- Form fields have labels tied by `for`/`id` (use `form_with` helpers). Errors are linked with `aria-describedby`.
- Do not use color as the only signal (status badges always include text).
- Respect `prefers-reduced-motion`.

---

## 8. Emails

- Same palette and tone. Single column, 600px max width, system font, inline CSS, simple order table, one clear button or none. No images required. Include a plain text version.

---

## 9. UI checklist (run before calling any UI feature done)

- [ ] Uses only color tokens and the type sizes above. No gradients, no oversized text, no emoji.
- [ ] Looks good and works at 360px, 768px and 1280px widths.
- [ ] Keyboard only walk through works. Focus is always visible.
- [ ] Every form shows field level errors and keeps entered values.
- [ ] Empty state, loading state and error state exist where relevant.
- [ ] Destructive actions have a confirm step.
- [ ] Copy is short and plain. Same words for same things.
- [ ] No layout shift when images load (fixed aspect ratios).
- [ ] Page has a unique `<title>` and one `h1`.
- [ ] Compared against the "What we do NOT want" list in section 1.
