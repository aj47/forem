import { h, Fragment } from 'preact';
import { memo } from 'preact/compat';
import { filterXSS } from 'xss';

/**
 * Component which renders the article metadata detail in an article preview card.
 *
 * @param {object} props
 * @param {string} props.title The article's title
 * @param {string} props.description The article's description
 * @param {string} props.preview_content The article's preview content
 * @param {string} props.path The article's path
 * @param {number} props.reading_time The article's reading time in minutes
 * @param {string} props.readable_publish_date The article's formatted publish date
 * @param {array} props.tag_list The article's tags
 * @param {string} props.cover_image The article's cover image URL
 * @param {object} props.user The article's author information
 * @param {object} props.organization The article's organization information (optional)
 */
export const ArticleMetadata = memo(
  ({
    title,
    description,
    preview_content,
    path,
    reading_time,
    readable_publish_date,
    tag_list,
    cover_image,
    user,
    organization
  }) => {
    const displayContent = preview_content || description || 'No preview available';
    const authorName = organization ? organization.name : user.name;
    const authorPath = organization ? `/${organization.slug}` : `/${user.username}`;
    const authorImage = organization ? organization.profile_image_90 : user.profile_image_90;

    return (
      <Fragment>
        {cover_image && (
          <div className="article-preview-cover mb-3">
            <img
              src={cover_image}
              alt={title}
              className="w-100 radius-default"
              style={{ maxHeight: '120px', objectFit: 'cover' }}
            />
          </div>
        )}

        <div className="article-preview-content">
          <h3 className="article-preview-title fs-l fw-bold lh-tight mb-2">
            <a href={path} className="crayons-link">
              {title}
            </a>
          </h3>

          <div className="article-preview-text color-base-70 fs-s mb-3 lh-base">
            {displayContent}
          </div>

          {tag_list && tag_list.length > 0 && (
            <div className="article-preview-tags mb-3">
              {tag_list.slice(0, 3).map((tag) => (
                <a
                  key={tag}
                  href={`/t/${tag}`}
                  className="crayons-tag crayons-tag--monochrome mr-1"
                >
                  <span className="crayons-tag__prefix">#</span>
                  {tag}
                </a>
              ))}
              {tag_list.length > 3 && (
                <span className="color-base-60 fs-xs">+{tag_list.length - 3} more</span>
              )}
            </div>
          )}

          <div className="article-preview-meta">
            <div className="article-preview-author flex items-center mb-2">
              <a href={authorPath} className="flex items-center crayons-link">
                <span className="crayons-avatar crayons-avatar--s mr-2 shrink-0">
                  <img
                    src={authorImage}
                    className="crayons-avatar__image"
                    alt={authorName}
                    loading="lazy"
                  />
                </span>
                <span className="fs-s">{authorName}</span>
              </a>
            </div>

            <div className="article-preview-details fs-xs color-base-60">
              <span>{readable_publish_date}</span>
              {reading_time && (
                <span> • {reading_time} min read</span>
              )}
            </div>
          </div>
        </div>
      </Fragment>
    );
  },
);
