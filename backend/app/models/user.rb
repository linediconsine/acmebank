class User < ApplicationRecord
  has_secure_password
  has_one :game, dependent: :destroy

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, length: { maximum: 254 },
    format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: true
  validates :password, length: { minimum: 12 }, if: -> { password.present? }
  validates :language, inclusion: { in: %w[en es] }, allow_nil: true
end
