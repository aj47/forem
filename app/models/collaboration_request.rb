class CollaborationRequest < ApplicationRecord
  include Purgeable

  enum status: { pending: 0, accepted: 1, rejected: 2, expired: 3 }

  belongs_to :article
  belongs_to :requester, class_name: "User"
  belongs_to :recipient, class_name: "User"

  validates :status, presence: true
  validates :article_id, :requester_id, :recipient_id, presence: true
  validates :requester_id, exclusion: { in: ->(cr) { [cr.recipient_id] }, message: I18n.t("models.collaboration_request.cannot_request_self") }
  validate :article_must_be_published

  # Ensure only one active pending request per article/requester/recipient
  validates :requester_id, uniqueness: { scope: %i[recipient_id article_id status], message: I18n.t("models.collaboration_request.duplicate_pending"), conditions: -> { where(status: :pending) } }

  after_commit :bust_related_caches
  after_create_commit :enqueue_created_notifications
  after_update_commit :enqueue_status_change_notifications, if: -> { saved_change_to_status? }

  def self.searchable_columns
    %w[id message status]
  end

  private

  def article_must_be_published
    errors.add(:article, I18n.t("models.collaboration_request.article_not_published")) unless article&.published?
  end

  def bust_related_caches
    EdgeCache::BustArticle.call(article)
    EdgeCache::BustUser.call(requester)
    EdgeCache::BustUser.call(recipient)
  end

  def enqueue_created_notifications
    Notifications::CollaborationRequestWorker.perform_async(id, "created")
    CollaborationRequests::SendEmailNotificationWorker.perform_async(id, "created")
  end

  def enqueue_status_change_notifications
    Notifications::CollaborationRequestWorker.perform_async(id, status)
    CollaborationRequests::SendEmailNotificationWorker.perform_async(id, status)
  end
end

