## Article Title Hover Preview — Comparative Analysis

### Executive summary
Both branches implement an article preview on hover of the article title, modeled after the existing author preview. Augment’s branch favors progressive enhancement (anchor remains a link; preview is additive), introduces dedicated styles, centralizes article preview logic, and adds i18n, but misses dynamic/JS-rendered feeds. Cursor’s branch integrates the feature into multiple render paths (server ERB, Preact component, and JS feed builder), includes controller tests, but turns the clickable title into a button in some contexts (potential UX/a11y regression) and spreads logic across files.

Recommendation: Prefer Augment’s approach as the base (keeps the title as a proper link, clearer modularization and i18n), then borrow Cursor’s coverage for dynamic content (buildArticleHTML path) and tests. See “Suggested next steps”.

---

### Commits
- cursor-sonnet-4: d93cb44b0 “Add article preview cards functionality”
- augment-hover-title: 493b2d6f9 “Add article preview card hover functionality with title display”

Both are single-commit branches diverging from main.

---

### Backend API differences
Common:
- New controller: app/controllers/article_preview_cards_controller.rb
- Route: resources :article_preview_cards, only: %i[show]
- JSON Jbuilder view: app/views/article_preview_cards/show.json.jbuilder

Differences:
- Controller
  - Cursor: fetches Article.published.includes(:user, :organization, :tags).find(params[:id])
  - Augment: same but .decorate, enabling helpers (e.g., profile_image_90, processed_html)

- JSON schema
  - Cursor
    - Fields: id, title, description, readable_publish_date, reading_time, comments_count, public_reactions_count, path
    - author { id, name, username, profile_image (via profile_image_url_for 90) }
    - organization { id, name, slug, profile_image }
    - cover_image (cloud_cover_url), published_at (ISO), tags (array), url (URL.article)
  - Augment
    - Fields: id, title, description, reading_time, published_at, comments_count, public_reactions_count, url
    - cover_image (conditional), tag_list (array), body_preview (truncate(strip_tags(processed_html)))
    - user { id, name, username, profile_image_90 }
    - organization { id, name, slug, profile_image_90 }
    - created_at (ISO of published_at)

Notes:
- Augment’s decorator-based data fits its richer client card (body_preview, 90px avatars). Cursor returns readable_publish_date; Augment returns ISO and computes relative time client-side.

---

### Frontend implementation
Files involved
- Cursor
  - app/javascript/previewCards/feedPreviewCards.jsx
  - app/javascript/previewCards/ArticleMetadata.jsx (new component)
  - app/javascript/articles/components/ContentTitle.jsx (modified)
  - app/assets/javascripts/utilities/buildArticleHTML.js (modified)
  - app/views/articles/_single_story.html.erb (modified)
  - app/assets/stylesheets/components/profile-preview-card.scss (extended with article preview rules)
  - spec/controllers/article_preview_cards_controller_spec.rb (tests)

- Augment
  - app/javascript/previewCards/articlePreviewCards.jsx (new)
  - app/javascript/previewCards/feedPreviewCards.jsx (integrates articlePreviewCards)
  - app/views/articles/_single_story.html.erb (modified)
  - app/views/shared/_article_preview_card.html.erb (new, not wired in current diff)
  - app/assets/stylesheets/components/article-preview-card.scss (new) + import in crayons.scss
  - config/locales/views/articles/en.yml (adds t("views.articles.preview"))

Trigger & markup strategy
- Cursor
  - Replaces the title link with a button (.article-preview-card__trigger) next to a hidden navigation link elsewhere in the card.
  - Dropdown content id: article-preview-content-<id>
  - Also updates Preact ContentTitle.jsx and the legacy buildArticleHTML.js HTML builder to include the same trigger/content structure. This ensures previews work in server-rendered lists, Preact-driven lists, and dynamically rendered feeds/search.

- Augment
  - Keeps the title as an anchor link and uses a data attribute on the anchor: [data-article-preview-trigger="<id>"]
  - Dropdown content id: story-article-preview-content-<id>
  - Initializes a dropdown for each trigger by assigning a runtime id article-preview-trigger-<id> to the anchor, preserving normal navigation on click.
  - Adds skeleton placeholder markup in the dropdown until JSON loads.
  - Does not modify buildArticleHTML.js, so JS-rendered content will not have the data-article-preview-trigger markup yet; previews will therefore be missing in those client-rendered contexts.

Initialization and event handling
- Cursor
  - feedPreviewCards.jsx enhanced to support both author and article preview cards.
  - Listeners on mouseover/focusin check for .article-preview-card__trigger to fetch metadata lazily.
  - Initializes dropdowns for button[id^=article-preview-trigger]:not([data-initialized])
  - Adds a MutationObserver to re-initialize on dynamic DOM changes.

- Augment
  - New articlePreviewCards.jsx encapsulates article preview logic and caching.
  - feedPreviewCards.jsx imports initializeArticlePreviewCards and listenForHoveredOrFocusedArticleCards and delegates to them.
  - Event handler uses event.target.closest('[data-article-preview-trigger]') for robustness.
  - MutationObserver re-inits article preview cards; feeds reposition on scroll.

Fetching & caching
- Both cache JSON responses by articleId; both fetch on first hover or focus.
- Cursor requests via '@utilities/http/request'; Augment via '@utilities/http'. Both are valid in this codebase.

Rendering
- Cursor
  - Renders a Preact component ArticleMetadata with cover image, description, readable date, reading time, reactions/comments, optional org link, and tags list.
  - Applies some layout/typography using shared styles and extends profile-preview-card.scss for article preview.

- Augment
  - Renders a full card-like layout inline in JSX: cover image (64px avatar style), title, body preview (derived from processed_html), author/org mini row, relative time + reading time, top 3 tags, footer with reactions/comments and “Read more” button.
  - Includes skeleton lines while loading, and dedicated SCSS including line-clamp utilities.

Coverage & cohesion
- Cursor: High coverage across server-rendered, Preact, and legacy JS-built feeds. Logic is spread across more files but ensures consistency wherever lists are created.
- Augment: Cleaner separation (a dedicated module and SCSS, i18n for aria-label), solid for server-rendered pages; however, it doesn’t yet update JS-built feeds, so previews won’t appear there.

---

### Styling
- Cursor: Adds article preview styles inside profile-preview-card.scss (shared variables, dropdown hover behavior). No dedicated line-clamp utilities.
- Augment: Adds app/assets/stylesheets/components/article-preview-card.scss and imports it in crayons.scss. Includes dropdown behavior and utility classes like .line-clamp-2/3 for clamped text. More self-contained and maintainable.

---

### Accessibility & UX
- Cursor
  - Title is a button triggering the dropdown, not a link. Navigation relies on a separate hidden link elsewhere in the card. This may be surprising to users expecting the title to be clickable and may have SEO implications where link prominence matters.
  - ARIA labeling is mostly hardcoded strings in JSX.

- Augment
  - Title remains a standard anchor link; hover/focus triggers preview without disabling normal navigation—better progressive enhancement.
  - Uses i18n key views.articles.preview for aria-labels.
  - Provides skeleton placeholders (perceived performance and clarity).

---

### Tests
- Cursor adds controller spec (ArticlePreviewCardsController) verifying happy-path JSON shape and 404 behavior for invalid/unpublished ids.
- Augment has no tests added in this diff.

---

### Localization
- Augment introduces views.articles.preview, used in aria-labels. Cursor’s strings are embedded in JSX/ERB without i18n for this feature.

---

### Performance considerations
- Both branches lazy-load preview JSON and cache responses by articleId.
- Augment’s card is slightly richer visually and may include a small image in the preview; both approaches conditionally render cover images to reduce layout jump.
- Both wire dropdown reposition listeners on scroll and clean up on page changes.

---

### Risks and edge cases
- Cursor
  - Title no longer being a link can frustrate users and screen reader expectations; could hurt CTR.
  - More moving parts (ERB + Preact + legacy JS builder) increases maintenance burden and the chance of markup drift.

- Augment
  - Incomplete coverage: dynamic content produced by buildArticleHTML.js lacks the new data-article-preview-trigger attributes, so previews won’t appear in those contexts until updated.
  - The added shared partial _article_preview_card.html.erb isn’t referenced in current diffs; dead code unless wired in.
  - Depends on decorators; ensure decorate is safe in all environments.

---

### Recommendation
Adopt Augment’s architecture as the base for production:
- Keeps the title as a clickable link (progressive enhancement and a11y win)
- Cleaner separation and dedicated styling
- i18n-ready labels

Then integrate Cursor’s coverage and tests:
- Update legacy/dynamic feed builder (buildArticleHTML.js) to emit Augment’s data-article-preview-trigger markup and content ids so previews work consistently.
- Port/extend Cursor’s controller spec to validate Augment’s JSON schema (or add a new spec for the schema Augment returns).

---

### Suggested next steps
1) Standardize markup and ids
   - Keep Augment’s trigger pattern: anchor with data-article-preview-trigger and content id story-article-preview-content-<id>.
   - Ensure ContentTitle.jsx and any other Preact/server renderers use the same attributes.

2) Cover dynamic content
   - Modify app/assets/javascripts/utilities/buildArticleHTML.js to output the same Augment trigger/content structure instead of button + id patterns. This restores previews for JS-rendered feeds/search.

3) Tests
   - Add a controller spec analogous to Cursor’s, updated to assert Augment’s JSON fields (body_preview, tag_list, profile_image_90, etc.).
   - Optionally add a request spec for unpublished/invalid ids.

4) Remove or wire the shared partial
   - If keeping the Rails partial app/views/shared/_article_preview_card.html.erb, render it where appropriate, or remove it to avoid dead code.

5) Polish
   - Confirm request import path consistency ('@utilities/http' vs '@utilities/http/request').
   - Verify a11y: keyboard focus shows preview and standard Enter/click navigates.
   - Consider analytics on preview opens.

6) Documentation
   - Document the trigger interface (data-article-preview-trigger) and expected JSON fields to help future contributors keep parity across renderers.

---

### Appendix — Quick pros/cons
- Augment pros: keeps anchor link; modular; i18n; dedicated styles; skeletons.
- Augment cons: missing dynamic feed path; unused partial; no tests in diff.
- Cursor pros: comprehensive coverage incl. dynamic feeds; added tests.
- Cursor cons: title becomes button (UX/a11y/SEO risk); logic spread across multiple places; fewer i18n hooks.

