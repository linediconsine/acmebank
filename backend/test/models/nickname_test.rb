require "test_helper"

class NicknameTest < ActiveSupport::TestCase
  test "nicknames are trimmed, collapsed and length-limited" do
    user = create_user(email: "ana@example.com", nickname: "  Ana   María  ")
    assert_equal "Ana María", user.nickname

    [ nil, "", "ab", "a" * 21 ].each do |nickname|
      user.nickname = nickname
      assert_not user.valid?, nickname.inspect
      assert user.errors.of_kind?(:nickname, :blank) || user.errors.of_kind?(:nickname, :too_short) ||
        user.errors.of_kind?(:nickname, :too_long), nickname.inspect
    end
  end

  test "nicknames allow letters of any language but no emails or markup" do
    user = create_user(email: "ana@example.com")
    [ "Ñandú_99", "José-Luis", "Player 1" ].each do |nickname|
      user.nickname = nickname
      assert user.valid?, nickname
    end
    [ "ana@example.com", "<b>Ana</b>", "-Ana", "🙂🙂🙂" ].each do |nickname|
      user.nickname = nickname
      assert_not user.valid?, nickname
    end
  end

  test "nicknames are unique regardless of case, including accented letters" do
    create_user(email: "ana@example.com", nickname: "Ñoño")
    other = User.new(email: "ben@example.com", password: "a secure password", nickname: "ÑOÑO")
    assert_not other.valid?
    assert other.errors.of_kind?(:nickname, :taken)
  end

  test "a nickname claimed between validation and insert is reported as taken" do
    create_user(email: "ana@example.com", nickname: "Ana")
    racer = User.new(email: "ben@example.com", password: "a secure password", nickname: "ana")
    # Simulate the other request committing after this one passed validation.
    racer.define_singleton_method(:save) { |**| raise ActiveRecord::RecordNotUnique }

    assert_not racer.save_unique
    assert racer.errors.of_kind?(:nickname, :taken)
  end

  test "the database rejects duplicate nicknames even without validation" do
    create_user(email: "ana@example.com", nickname: "Ana")
    duplicate = User.new(email: "ben@example.com", password: "a secure password", nickname: "ANA", nickname_key: "ana")
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save(validate: false) }
  end

  test "leaderboard visibility is on by default and must be true or false" do
    user = create_user(email: "ana@example.com")
    assert user.leaderboard_visible
    user.leaderboard_visible = nil
    assert_not user.valid?
  end
end
