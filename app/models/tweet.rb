class Tweet < ApplicationRecord
  belongs_to :user
  belongs_to :goal
  has_many :likes, dependent: :destroy

  # 実績ログの添付画像（Active Storage）
  has_one_attached :image
  attr_accessor :remove_image

  before_validation :set_user_from_goal, on: :create

  validates :body, presence: true
  validate :acceptable_image
  before_save :purge_image_if_requested

  # 指定したユーザーがすでに応援（いいね）しているか判定
  def liked_by?(user)
    return false if user.nil?

    likes.exists?(user_id: user.id)
  end

  # simple_calendar 表示用の日付定義（投稿日）
  def start_time
    created_at&.to_date
  end

  private

  def set_user_from_goal
    self.user ||= goal&.user
  end

  def purge_image_if_requested
    if ActiveModel::Type::Boolean.new.cast(remove_image) && image.attached? && attachment_changes["image"].blank?
      image.purge
    end
  end

  def acceptable_image
    return unless image.attached?

    if image.blob.byte_size > 5.megabytes
      errors.add(:image, "は5MB以下の画像を選択してください")
    end

    acceptable_types = ["image/jpeg", "image/png", "image/webp", "image/gif"]
    unless acceptable_types.include?(image.blob.content_type)
      errors.add(:image, "はJPEG、PNG、WebP、GIF形式のみアップロードできます")
    end
  end
end