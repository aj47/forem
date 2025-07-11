import { h } from 'preact';
import { articlePropTypes } from '../../common-prop-types';
import { MinimalArticlePreviewCard } from '../../articlePreviewCards/MinimalArticlePreviewCard';

export const ContentTitle = ({ article }) => {
  const triggerId = `story-article-preview-trigger-${article.id}`;
  const contentId = `story-article-preview-content-${article.id}`;
  // Compose the title HTML (with flare tags if needed)
  let titleHtml = '';
  if (article.class_name === 'PodcastEpisode') {
    titleHtml += '<span class="crayons-story__flare-tag">podcast</span>';
  }
  if (article.class_name === 'User') {
    titleHtml += '<span class="crayons-story__flare-tag" style="background: #5874d9; color: white;">person</span>';
  }
  if (article.title === '[Boost]') {
    titleHtml += `<span class='crayons-story__innertitle-boost'>Boosted by <a href='/${article.user.username}'>${article.user.name}</a></span>`;
  } else {
    titleHtml += filterXSS(article.title);
  }

  return (
    <h3 className={`crayons-story__title crayons-story__title-${article.type_of}`}>
      <MinimalArticlePreviewCard
        triggerId={triggerId}
        contentId={contentId}
        title={titleHtml}
        authorName={article.user?.name || ''}
        authorUsername={article.user?.username || ''}
        previewHtml={article.body_preview || ''}
        articleUrl={article.url}
      />
    </h3>
  );
};

ContentTitle.propTypes = {
  article: articlePropTypes.isRequired,
};

ContentTitle.displayName = 'ContentTitle';
