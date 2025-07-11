import { h } from 'preact';
import { articlePropTypes } from '../../common-prop-types';
import { MinimalArticlePreviewCard } from './MinimalArticlePreviewCard';

export const ContentTitle = ({ article }) => (
  <h3 className={`crayons-story__title crayons-story__title-${article.type_of}`}>
    <MinimalArticlePreviewCard
      triggerId={`article-preview-trigger-${article.id}`}
      contentId={`article-preview-content-${article.id}`}
      articleUrl={article.url}
      title={article.title}
      coverImage={article.main_image || article.cover_image}
      tags={article.tag_list || []}
      snippet={article.body_preview || (article.description && article.description.substring(0, 120))}
      authorName={article.user?.name}
      authorUsername={article.user?.username}
      authorProfileImage={article.user?.profile_image_90}
    />
  </h3>
);

ContentTitle.propTypes = {
  article: articlePropTypes.isRequired,
};

ContentTitle.displayName = 'ContentTitle';
