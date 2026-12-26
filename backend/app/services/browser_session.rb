class BrowserSession
  LIFETIME = 30.minutes

  def self.start(session, user)
    session[:browser_user_id] = user.id
    session[:browser_signed_in_at] = Time.current.to_i
  end

  def self.user(session)
    user_id = session[:browser_user_id]
    signed_in_at = session[:browser_signed_in_at]
    return clear(session) unless user_id.is_a?(Integer)
    return clear(session) unless signed_in_at.is_a?(Integer)

    age = Time.current.to_i - signed_in_at
    return clear(session) unless age.between?(0, LIFETIME.to_i)

    User.find_by(id: user_id) || clear(session)
  end

  def self.clear(session)
    session.delete(:browser_user_id)
    session.delete(:browser_signed_in_at)
    nil
  end
end
