class GoogleIdentity
  NICKNAME_PREFIX = "Player-"

  def self.authenticate(auth)
    subject = auth.dig("uid").to_s
    email = auth.dig("info", "email").to_s
    verified = auth.dig("info", "email_verified")
    return if subject.blank? || email.blank? || verified != true

    by_subject = User.find_by(google_subject: subject)
    by_email = User.find_by(email: email.strip.downcase)

    return link_existing(by_email, subject) if by_subject.nil? && by_email
    return by_subject if by_subject && (by_email.nil? || by_email == by_subject)

    by_subject.nil? && by_email.nil? ? create_account(subject, email) : nil
  rescue ActiveRecord::RecordNotUnique
    User.find_by(google_subject: subject)
  end

  def self.link_existing(user, subject)
    return if user.google_subject.present? && user.google_subject != subject

    user.update!(google_subject: subject)
    user
  end

  def self.create_account(subject, email)
    user = User.new(
      email:,
      google_subject: subject,
      password: SecureRandom.base58(32),
      nickname: unique_nickname
    )
    user.save_unique ? user : nil
  end

  def self.unique_nickname
    loop do
      nickname = "#{NICKNAME_PREFIX}#{SecureRandom.hex(4)}"
      return nickname unless User.exists?(nickname_key: nickname.downcase(:fold))
    end
  end

  private_class_method :link_existing, :create_account, :unique_nickname
end
