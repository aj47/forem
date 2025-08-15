import { h, render } from 'preact';
import { ArticleMetadata } from './ArticleMetadata';
import { createRootFragment } from '../shared/preact/preact-root-fragment';
import {
  initializeDropdown,
  getDropdownRepositionListener,
} from '@utilities/dropdownUtils';
import { request } from '@utilities/http/request';

const cachedArticleMetadata = {};

async function populateMissingMetadata(metadataPlaceholder) {
  const { articleId, fetched } = metadataPlaceholder.dataset;

  // If the metadata is already being fetched, do nothing
  if (fetched) {
    return;
  }
  metadataPlaceholder.dataset.fetched = 'true';

  const previouslyFetchedArticleMetadata = cachedArticleMetadata[articleId];

  if (previouslyFetchedArticleMetadata) {
    renderMetadata(previouslyFetchedArticleMetadata, metadataPlaceholder);
  } else {
    try {
      const response = await request(`/article_preview_cards/${articleId}`);
      const articleMetadata = await response.json();

      cachedArticleMetadata[articleId] = articleMetadata;
      renderMetadata(articleMetadata, metadataPlaceholder);
    } catch (error) {
      console.error('Failed to fetch article preview:', error);
      // Reset fetched flag so it can be retried
      metadataPlaceholder.dataset.fetched = 'false';
    }
  }
}

function renderMetadata(metadata, placeholder) {
  const container = placeholder.parentElement;

  render(
    <ArticleMetadata {...metadata} />,
    createRootFragment(container, placeholder),
  );
}

function checkForPreviewCardDetails(event) {
  const { target } = event;

  if (target.classList.contains('article-preview-card__trigger')) {
    const metadataPlaceholder = target.parentElement.getElementsByClassName(
      'article-preview-metadata-container',
    )[0];

    if (metadataPlaceholder) {
      // User is hovering over one of the article titles - and the metadata has not been fetched yet
      populateMissingMetadata(metadataPlaceholder);
    }
  }
}

export function listenForHoveredOrFocusedArticleCards() {
  const mainContent = document.getElementById('main-content');

  if (mainContent) {
    mainContent.addEventListener('mouseover', checkForPreviewCardDetails);
    mainContent.addEventListener('focusin', checkForPreviewCardDetails);
  }
}

export function initializeFeedArticlePreviewCards() {
  // Select all article preview card triggers that haven't already been initialized
  const allPreviewCardTriggers = document.querySelectorAll(
    'button[id^=article-preview-trigger]:not([data-initialized])',
  );

  for (const previewTrigger of allPreviewCardTriggers) {
    const dropdownContentId = previewTrigger.getAttribute('aria-controls');
    const dropdownElement = document.getElementById(dropdownContentId);

    if (dropdownElement) {
      initializeDropdown({
        triggerElementId: previewTrigger.id,
        dropdownContentId,
        onOpen: () => dropdownElement?.classList.add('showing'),
        onClose: () => dropdownElement?.classList.remove('showing'),
      });

      previewTrigger.dataset.initialized = true;
    }
  }
}

const observer = new MutationObserver((mutationsList) => {
  mutationsList.forEach((mutation) => {
    if (mutation.type === 'childList') {
      initializeFeedArticlePreviewCards();
    }
  });
});

if (document.getElementById('index-container')) {
  observer.observe(document.getElementById('index-container'), {
    childList: true,
    subtree: true,
  });
}

// Preview card dropdowns reposition on scroll
const dropdownRepositionListener = getDropdownRepositionListener();
document.addEventListener('scroll', dropdownRepositionListener);

InstantClick.on('change', () => {
  observer.disconnect();
  document.removeEventListener('scroll', dropdownRepositionListener);
});

window.addEventListener('beforeunload', () => {
  observer.disconnect();
  document.removeEventListener('scroll', dropdownRepositionListener);
});
