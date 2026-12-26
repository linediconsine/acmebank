require "test_helper"

class GoogleIdentityTest < ActiveSupport::TestCase
  def auth(subject:, email:, verified: true)
    {
      "uid" => subject,
      "extra" => { "id_info" => {} },
      "info" => { "email" => email, "email_verified" => verified }
    }
  end

  test "creates an account from a verified Google identity" do
    user = GoogleIdentity.authenticate(auth(subject: "google-1", email: "Player@Example.com"))

    assert user
    assert_equal "player@example.com", user.email
    assert_equal "google-1", user.google_subject
    assert_match(/\APlayer-[0-9a-f]{8}\z/, user.nickname)
    assert user.password_digest.present?
  end

  test "links a verified subject to an existing email" do
    existing = create_user(email: "linked@example.com")

    user = GoogleIdentity.authenticate(auth(subject: "google-2", email: "LINKED@example.com"))

    assert_equal existing, user
    assert_equal "google-2", existing.reload.google_subject
  end

  test "returns the user for an existing subject" do
    existing = create_user(email: "known@example.com", google_subject: "google-3")

    user = GoogleIdentity.authenticate(auth(subject: "google-3", email: "known@example.com"))

    assert_equal existing, user
    assert_equal 1, User.where(google_subject: "google-3").count
  end

  test "rejects missing unverified and conflicting identities" do
    owner = create_user(email: "owner@example.com", google_subject: "owner-subject")
    other = create_user(email: "other@example.com")

    assert_nil GoogleIdentity.authenticate(auth(subject: "", email: "new@example.com"))
    assert_nil GoogleIdentity.authenticate(auth(subject: "subject", email: ""))
    assert_nil GoogleIdentity.authenticate(auth(subject: "subject", email: "new@example.com", verified: false))
    assert_nil GoogleIdentity.authenticate(auth(subject: "owner-subject", email: "other@example.com"))
    assert_nil GoogleIdentity.authenticate(auth(subject: "replacement-subject", email: owner.email))
    assert_equal "owner-subject", owner.reload.google_subject
    assert_nil other.reload.google_subject
  end
end
