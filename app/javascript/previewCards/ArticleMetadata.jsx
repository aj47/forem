import { h, Fragment } from 'preact';
import { memo } from 'preact/compat';

/**
 * Component which renders the article metadata detail in an article preview card.
 *
 * @param {object} props
 * @param {string} props.description The article's description
 * @param {string} props.readable_publish_date The article's publish date string
 * @param {number} props.reading_time The article's reading time in minutes
 * @param {number} props.comments_count The number of comments
 * @param {number} props.public_reactions_count The number of reactions
 * @param {array} props.tags The article's tags
 * @param {string} props.cover_image The article's cover image URL
 * @param {object} props.author The article's author info
 * @param {object} props.organization The article's organization info (optional)
 */
export const ArticleMetadata = memo(
  ({
    description,
    readable_publish_date,
    reading_time,
    comments_count,
    public_reactions_count,
    tags = [],
    cover_image,
    author,
    organization
  }) => {
    return (
      <Fragment>
        {cover_image && (
          <div className="article-preview-cover mb-2">
            <img
              src={cover_image}
              alt=""
              className="w-100 radius-default"
              loading="lazy"
              style={{ maxHeight: '120px', objectFit: 'cover' }}
            />
          </div>
        )}

        {description && (
          <div className="color-base-70 mb-2 fs-s lh-tight">
            {description.length > 120 ? `${description.substring(0, 120)}...` : description}
          </div>
        )}

        <div className="article-metadata-details">
          <ul className="article-metadata-details-inner">
            <li>
              <div className="key">Published</div>
              <div className="value">
                <time className="date fs-xs">
                  {readable_publish_date}
                </time>
              </div>
            </li>

            {reading_time > 0 && (
              <li>
                <div className="key">Reading time</div>
                <div className="value fs-xs">
                  {reading_time} min read
                </div>
              </li>
            )}

            <li>
              <div className="key">Reactions</div>
              <div className="value fs-xs">
                ❤️ {public_reactions_count}
                {comments_count > 0 && (
                  <span className="ml-2">💬 {comments_count}</span>
                )}
              </div>
            </li>

            {organization && (
              <li>
                <div className="key">Organization</div>
                <div className="value fs-xs">
                  <a href={`/${organization.slug}`} className="crayons-link">
                    {organization.name}
                  </a>
                </div>
              </li>
            )}
          </ul>

          {tags.length > 0 && (
            <div className="article-preview-tags mt-2">
              {tags.slice(0, 4).map(tag => (
                <span key={tag} className="crayons-tag crayons-tag--monochrome fs-xs mr-1">
                  #{tag}
                </span>
              ))}
              {tags.length > 4 && (
                <span className="color-base-60 fs-xs">+{tags.length - 4} more</span>
              )}
            </div>
          )}
        </div>
      </Fragment>
    );
  },
);
