import { h } from 'preact';
import { articlePropTypes } from '../../common-prop-types';

export const ContentTitle = ({ article }) => (
  <h3 className={`crayons-story__title crayons-story__title-${article.type_of}`}>
    <div className="article-preview-card relative inline-block">
      <button
        id={`article-preview-trigger-${article.id}`}
        aria-controls={`article-preview-content-${article.id}`}
        className="article-preview-card__trigger crayons-btn crayons-btn--ghost p-0 -mx-1 border-0 bg-transparent fw-bold color-base-100"
        aria-label={`${article.title} article preview`}
        style={{ textAlign: 'left', whiteSpace: 'normal', lineHeight: 'inherit' }}
      >
        {article.class_name === 'PodcastEpisode' && (
          <span className="crayons-story__flare-tag">podcast</span>
        )}
        {article.class_name === 'User' && (
          <span
            className="crayons-story__flare-tag"
            style={{ background: '#5874d9', color: 'white' }}
          >
            person
          </span>
        )}
        {/* eslint-disable-next-line react/no-danger */}
        {article.title === '[Boost]' ? (
          <span className='crayons-story__innertitle-boost'>
            Boosted by <a href={`/${article.user.username}`}>{article.user.name}</a>
          </span>
        ) : (
          <span dangerouslySetInnerHTML={{ __html: filterXSS(article.title) }} />
        )}
      </button>

      <div
        id={`article-preview-content-${article.id}`}
        className="article-preview-card__content crayons-dropdown p-4 pt-0 branded-7"
        data-repositioning-dropdown="true"
        data-testid="article-preview-card"
        style={{ minWidth: '320px', maxWidth: '400px' }}
      >
        <div className="gap-4 grid">
          <div className="-mt-4">
            <a href={article.url} className="flex">
              <span className="crayons-link crayons-subtitle-2 mt-5 fw-bold">
                {/* eslint-disable-next-line react/no-danger */}
                <span dangerouslySetInnerHTML={{ __html: filterXSS(article.title) }} />
              </span>
            </a>
          </div>
          <div className="article-preview-metadata-container" data-article-id={article.id}></div>
        </div>
      </div>
    </div>
  </h3>
);

ContentTitle.propTypes = {
  article: articlePropTypes.isRequired,
};

ContentTitle.displayName = 'ContentTitle';
