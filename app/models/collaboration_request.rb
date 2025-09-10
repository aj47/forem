class CollaborationRequest < ApplicationRecord
  include Purgeable

  STATUSES = %w[pending accepted rejected expired].freeze

  belongs_to :requester, class_name: "User", foreign_key: :requester_id
  belongs_to :article
  belongs_to :subforem, optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :requester_id, uniqueness: { scope: :article_id }
  validates :message, length: { maximum: 1000 }
  validates :expires_at, presence: true

  validate :cannot_request_own_article
  validate :article_must_be_published
  validate :request_not_expired, on: :create

  scope :pending, -> { where(status: 'pending') }
  scope :accepted, -> { where(status: 'accepted') }
  scope :rejected, -> { where(status: 'rejected') }
  scope :expired, -> { where(status: 'expired') }
  scope :active, -> { where(status: %w[pending accepted]) }
  scope :for_article, ->(article) { where(article: article) }
  scope :for_requester, ->(user) { where(requester: user) }
  scope :for_author, ->(user) { joins(:article).where(articles: { user: user }) }
  scope :recent, -> { order(created_at: :desc) }
  scope :not_expired, -> { where('expires_at > ?', Time.current) }

  before_validation :set_expires_at, on: :create
  before_validation :set_subforem_from_article

  after_create :send_notification_async
  after_update :send_response_notification_async, if: :saved_change_to_status?
  after_save :bust_cache
  after_destroy :bust_cache
  after_save :update_user_activity
  after_destroy :update_user_activity

  def author
    article.user
  end

  def pending?
    status == 'pending'
  end

  def accepted?
    status == 'accepted'
  end

  def rejected?
    status == 'rejected'
  end

  def expired?
    status == 'expired' || (pending? && expires_at < Time.current)
  end

  def can_be_responded_to?
    pending? && !expired?
  end

  def accept!
    return false unless can_be_responded_to?

    update!(status: 'accepted', responded_at: Time.current)
  end

  def reject!
    return false unless can_be_responded_to?

    update!(status: 'rejected', responded_at: Time.current)
  end

  def expire!
    return false unless pending?

    update!(status: 'expired')
  end

  def self.expire_old_requests!
    pending.where('expires_at < ?', Time.current).update_all(status: 'expired')
  end

  private

  def cannot_request_own_article
    return unless article && requester

    if article.user_id == requester_id
      errors.add(:requester, "cannot request collaboration on own article")
    end
  end

  def article_must_be_published
    return unless article

    unless article.published?
      errors.add(:article, "must be published")
    end
  end

  def request_not_expired
    return unless expires_at

    if expires_at < Time.current
      errors.add(:expires_at, "cannot be in the past")
    end
  end

  def set_expires_at
    self.expires_at ||= 30.days.from_now
  end

  def set_subforem_from_article
    self.subforem_id ||= article&.subforem_id
  end

  def send_notification_async
    CollaborationRequests::SendNotificationWorker.perform_async(id)
  end

  def send_response_notification_async
    return unless %w[accepted rejected].include?(status)

    CollaborationRequests::SendResponseNotificationWorker.perform_async(id)
  end

  def bust_cache
    # Purge the collaboration request itself
    purge

    # Bust cache for the article page (to update collaboration request button)
    article.purge if article

    # Bust cache for user profiles (to update collaboration request counts)
    requester.purge if requester
    author.purge if author && author != requester
  end

  def update_user_activity
    # Update requester's activity to include this collaboration request
    requester.user_activity&.set_activity! if requester
  end
end
