# Test accounts for local development, reset by `make dev` and
# `make reset_testing_user`. See the README.
#
# Never create them anywhere else: their password is public.
return unless Rails.env.development?

password = "tester"

{
  "test_initial" => Rails.configuration.x.hanoi_disks,
  "test_20" => 20,
  "test_60" => 63
}.each do |name, disks|
  user = User.find_or_initialize_by(email: "#{name}@tester.com")
  user.update!(
    password: SecureRandom.hex, nickname: name, language: nil, leaderboard_visible: true, total_score: 0
  )
  # Stored directly because "tester" is shorter than sign-up allows.
  user.update_columns(password_digest: BCrypt::Password.create(password))

  game = Game.find_or_initialize_by(user: user)
  game.deal_board(disks)
  game.save!

  puts "Test account #{user.email} (password: #{password}): #{disks} disks"
end
