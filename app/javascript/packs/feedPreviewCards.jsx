import('../previewCards/feedPreviewCards').then(
  ({ initializeFeedPreviewCards, listenForHoveredOrFocusedStoryCards, initializeArticlePreviewCards }) => {
    initializeFeedPreviewCards();
    listenForHoveredOrFocusedStoryCards();
    initializeArticlePreviewCards();
  },
);
