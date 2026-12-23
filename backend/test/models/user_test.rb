require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "language is unset by default and supports English and Spanish" do
    user = User.new(email: "language@example.com", password: "a secure password", nickname: "Polyglot")

    assert_nil user.language
    assert user.valid?
    %w[en es].each do |language|
      user.language = language
      assert user.valid?
    end
  end

  test "unsupported language values are invalid" do
    user = User.new(email: "language@example.com", password: "a secure password", nickname: "Polyglot")
    [ "", "fr", "es-MX" ].each do |language|
      user.language = language
      assert_not user.valid?
      assert_includes user.errors.attribute_names, :language
    end
  end
end
