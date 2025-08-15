import('../articlePreviewCards/feedArticlePreviewCards').then(
  ({ initializeFeedArticlePreviewCards, listenForHoveredOrFocusedArticleCards }) => {
    initializeFeedArticlePreviewCards();
    listenForHoveredOrFocusedArticleCards();
  },
);
