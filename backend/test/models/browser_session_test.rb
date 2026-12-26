require "test_helper"

class BrowserSessionTest < ActiveSupport::TestCase
  setup do
    @user = create_user(email: "session@example.com")
  end

  test "starts and resolves a browser session" do
    session = {}

    BrowserSession.start(session, @user)

    assert_equal @user, BrowserSession.user(session)
  end

  test "rejects missing malformed future and expired session values" do
    now = Time.current.to_i
    [
      {},
      { browser_user_id: @user.id },
      { browser_user_id: @user.id.to_s, browser_signed_in_at: now },
      { browser_user_id: @user.id, browser_signed_in_at: now.to_s },
      { browser_user_id: @user.id, browser_signed_in_at: now + 1 },
      { browser_user_id: @user.id, browser_signed_in_at: now - BrowserSession::LIFETIME.to_i - 1 }
    ].each do |session|
      assert_nil BrowserSession.user(session)
      assert_not session.key?(:browser_user_id)
      assert_not session.key?(:browser_signed_in_at)
    end
  end

  test "clears a session whose user no longer exists" do
    session = {}
    BrowserSession.start(session, @user)
    @user.destroy!

    assert_nil BrowserSession.user(session)
    assert_empty session
  end
end
