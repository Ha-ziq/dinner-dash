# NN: Feature name

Status: done / partly done (say what is missing) | Date: YYYY-MM-DD | Branch: feature/NN-short-name

> Keep this whole doc under 60 lines. Plain, simple English. Short sentences. Fill every section, no filler. If a section does not apply, write "None".

## 1. What was done

3 to 5 lines. What can a user or admin do now that they could not do before?

## 2. How it works

Follow one real request from browser to database and back. Number the steps (5 to 8) and name the file at each step. Example: "1. Browser sends POST /cart_items. 2. routes.rb sends it to CartItemsController#create. 3. The controller calls Cart#add_item. 4. ..."

If a Rails concept is used for the first time in the project (strong params, enum, scope, Turbo Stream, Pundit policy, and so on), add one line explaining it right where it appears.

## 3. Files and database

- Created: `path` : what it is for (one line each)
- Changed: `path` : what changed and why (one line each). Include changes to earlier features here.
- Database: migration names, tables, columns, indexes, constraints. Or "None".
- Gems added: name and why. Or "None".

## 4. Rules and edge cases

Short bullets. Each one says what happens in an odd case. Example: "Item retired while in a cart: the cart shows a warning and checkout is blocked until it is removed." Include who can access what and how it is enforced.

## 5. Decisions and assumptions

One line each: what was chosen, why, and what was not chosen.

## 6. Tests

Spec files added or changed, and the command to run them. Paste the real summary line from the last full run.

## 7. Try it

3 to 6 steps to check the feature in the browser, including which account to use.

## 8. Say it to my lead

3 to 5 short sentences the developer can say out loud to explain this feature.

## Later changes

Dated one line per later change. Format: YYYY-MM-DD: what changed and why.