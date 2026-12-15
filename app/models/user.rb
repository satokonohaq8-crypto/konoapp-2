class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # プロフィール画像（Active Storage）
  has_one_attached :avatar
  attr_accessor :remove_avatar

  AVATAR_PRESETS = %w[cat dog rabbit bear bard fox penguin horse shika syake].freeze

  has_many :goals, dependent: :destroy
  has_many :tweets, dependent: :destroy
  has_many :likes, dependent: :destroy

  # フォロー・フォロワー関係
  has_many :active_relationships, class_name: "Relationship",
                                  foreign_key: "follower_id",
                                  dependent: :destroy
  has_many :passive_relationships, class_name: "Relationship",
                                   foreign_key: "followed_id",
                                   dependent: :destroy
  has_many :following, through: :active_relationships, source: :followed
  has_many :followers, through: :passive_relationships, source: :follower

  # 公開アカウントのみ絞り込むスコープ
  scope :public_accounts, -> { where(is_private: [false, nil]) }

  validates :avatar_preset, inclusion: { in: AVATAR_PRESETS }, allow_blank: true
  validate :acceptable_avatar
  before_save :purge_avatar_if_requested

  def follow(other_user)
    following << other_user unless self == other_user
  end

  def unfollow(other_user)
    active_relationships.find_by(followed_id: other_user.id)&.destroy
  end

  def following?(other_user)
    following.include?(other_user)
  end

  # 自分が獲得した応援（いいね）の合計数
  def total_likes_received
    Like.joins(tweet: :goal).where(goals: { user_id: id }).count
  end

  # 非公開アカウントかどうか
  def private_account?
    is_private == true
  end

  private

  def purge_avatar_if_requested
    if ActiveModel::Type::Boolean.new.cast(remove_avatar) && avatar.attached? && attachment_changes["avatar"].blank?
      avatar.purge
    end
  end

  def acceptable_avatar
    return unless avatar.attached?

    if avatar.blob.byte_size > 5.megabytes
      errors.add(:avatar, "は5MB以下の画像を選択してください")
    end

    acceptable_types = ["image/jpeg", "image/png", "image/webp", "image/gif"]
    unless acceptable_types.include?(avatar.blob.content_type)
      errors.add(:avatar, "はJPEG、PNG、WebP、GIF形式のみアップロードできます")
    end
  end
end