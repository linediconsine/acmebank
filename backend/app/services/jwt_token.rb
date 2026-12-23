class JwtToken
  LIFETIME = 30.minutes
  ALGORITHM = "HS256"

  def self.issue(user)
    now = Time.current.to_i
    JWT.encode({ sub: user.id.to_s, iat: now, exp: now + LIFETIME.to_i },
      Rails.configuration.x.jwt_secret, ALGORITHM)
  end

  def self.user(token)
    payload, = JWT.decode(token, Rails.configuration.x.jwt_secret, true,
      algorithm: ALGORITHM, required_claims: %w[sub iat exp], verify_iat: true)
    return unless payload["sub"].is_a?(String) && payload["sub"].match?(/\A[1-9]\d*\z/)
    return unless payload["iat"].is_a?(Integer) && payload["exp"].is_a?(Integer)

    User.find_by(id: payload["sub"])
  rescue JWT::DecodeError
    nil
  end
end
