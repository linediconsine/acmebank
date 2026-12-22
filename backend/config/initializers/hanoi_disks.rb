value = ENV.fetch("HANOI_DISKS", "3")
unless value.match?(/\A(?:[1-9]|[1-5][0-9]|6[0-4])\z/)
  raise "HANOI_DISKS must be an integer from 1 to 64"
end

Rails.application.config.x.hanoi_disks = value.to_i
