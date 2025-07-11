import { h } from 'preact';

export const MinimalArticlePreviewCard = ({
  triggerId,
  contentId,
  title,
  authorName,
  authorUsername,
  previewHtml,
  articleUrl
}) => (
  <div class="article-preview-card relative mb-4 s:mb-0 fw-medium hidden m:inline-block">
    <button
      id={triggerId}
      aria-controls={contentId}
      class="article-preview-card__trigger fs-s p-1 crayons-btn crayons-btn--ghost -ml-1 -my-2"
      aria-label={`Preview of article: ${title}`}
    >
      <span dangerouslySetInnerHTML={{ __html: title }} />
    </button>
    <div
      id={contentId}
      class="article-preview-card__content crayons-dropdown p-4 pt-0 branded-7"
      style="border-top-color: var(--card-color);"
      data-testid="article-preview-card"
    >
      <div class="gap-4 grid">
        <div class="-mt-4">
          <a href={articleUrl} class="crayons-link fw-bold fs-l">
            <span dangerouslySetInnerHTML={{ __html: title }} />
          </a>
          <div class="mt-2 fs-s">
            by <a href={`/${authorUsername}`} class="crayons-link">{authorName}</a>
          </div>
        </div>
        <div class="mt-4 article-preview-body text-styles" dangerouslySetInnerHTML={{ __html: previewHtml }} />
      </div>
    </div>
  </div>
);
