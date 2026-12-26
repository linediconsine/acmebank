class User < ApplicationRecord
  NICKNAME_LENGTH = 3..20
  # Letters of any language, digits, spaces, "_" and "-". No "@", so no emails.
  NICKNAME_FORMAT = /\A[\p{L}\p{N}][\p{L}\p{N} _-]*\z/

  has_secure_password
  has_one :game, dependent: :destroy

  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :nickname, with: ->(nickname) { nickname.unicode_normalize(:nfc).squish }

  # Uniqueness is checked on this case-folded copy, because SQLite's lower()
  # only handles ASCII.
  before_validation { self.nickname_key = nickname&.downcase(:fold) }

  validates :email, presence: true, length: { maximum: 254 },
    format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: true
  validates :password, length: { minimum: 12 }, if: -> { password.present? }
  validates :language, inclusion: { in: %w[en es] }, allow_nil: true
  validates :google_subject, uniqueness: true, allow_nil: true
  validates :nickname, presence: true
  validates :nickname, length: { in: NICKNAME_LENGTH }, format: { with: NICKNAME_FORMAT }, allow_blank: true
  validate :nickname_must_be_unused
  validates :leaderboard_visible, inclusion: { in: [ true, false ] }

  # Like `save`, but an email or nickname claimed by a concurrent request
  # becomes a validation error instead of an exception.
  def save_unique
    save
  rescue ActiveRecord::RecordNotUnique
    valid?
    false
  end

  private

  def nickname_must_be_unused
    return if nickname_key.blank?

    errors.add(:nickname, :taken) if User.where.not(id: id).exists?(nickname_key: nickname_key)
  end
end
