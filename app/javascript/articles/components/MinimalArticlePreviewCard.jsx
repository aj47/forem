import { h } from 'preact';

export const MinimalArticlePreviewCard = ({
  triggerId,
  contentId,
  articleUrl,
  title,
  coverImage,
  tags = [],
  snippet,
  authorName,
  authorUsername,
  authorProfileImage,
}) => (
  <div class="profile-preview-card relative mb-4 s:mb-0 fw-medium hidden m:inline-block">
    <button
      id={triggerId}
      aria-controls={contentId}
      class="profile-preview-card__trigger fs-s p-1 crayons-btn crayons-btn--ghost -ml-1 -my-2"
      aria-label={`${title} preview details`}
    >
      <span dangerouslySetInnerHTML={{ __html: title }} />
    </button>
    <div
      id={contentId}
      class="profile-preview-card__content crayons-dropdown p-4 pt-0 branded-7"
      style="border-top-color: var(--card-color);"
      data-repositioning-dropdown="true"
      data-testid="article-preview-card"
    >
      <div class="gap-4 grid">
        {coverImage && (
          <div class="mb-2">
            <img src={coverImage} alt="Article cover" class="w-100 radius-default" style="max-height:120px;object-fit:cover;" loading="lazy" />
          </div>
        )}
        <div class="mb-2">
          <a href={articleUrl} class="crayons-link fw-bold fs-l" dangerouslySetInnerHTML={{ __html: title }} />
        </div>
        {tags.length > 0 && (
          <div class="mb-2 flex flex-wrap gap-1">
            {tags.map((tag) => (
              <a href={`/t/${tag}`} class="crayons-tag crayons-tag--monochrome" key={tag}>
                #{tag}
              </a>
            ))}
          </div>
        )}
        {snippet && (
          <div class="color-base-70 fs-s mb-2" style="max-height: 4.5em; overflow: hidden; text-overflow: ellipsis;">{snippet}</div>
        )}
        <div class="flex items-center mt-2">
          <a href={`/${authorUsername}`} class="flex items-center">
            <span class="crayons-avatar crayons-avatar--s mr-2 shrink-0">
              <img src={authorProfileImage} class="crayons-avatar__image" alt="" loading="lazy" />
            </span>
            <span class="crayons-link crayons-subtitle-2">{authorName}</span>
          </a>
        </div>
      </div>
    </div>
  </div>
);
