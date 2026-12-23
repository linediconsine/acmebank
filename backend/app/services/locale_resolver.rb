class LocaleResolver
  SUPPORTED = %w[en es].freeze
  QUALITY = /\A(?:0(?:\.\d{0,3})?|1(?:\.0{0,3})?)\z/

  def self.resolve(account_language:, accept_language:)
    return account_language if SUPPORTED.include?(account_language)

    preferences = accept_language.to_s.split(",").filter_map.with_index do |entry, index|
      tag, *parameters = entry.strip.split(";").map(&:strip)
      next unless tag&.match?(/\A(?:en|es)(?:-[a-z0-9]+)*\z/i)

      quality_parameter = parameters.find { |parameter| parameter.match?(/\Aq=/i) }
      quality = quality_parameter ? quality_parameter[2..] : "1"
      next unless QUALITY.match?(quality) && quality.to_f.positive?

      [ tag.split("-").first.downcase, quality.to_f, index ]
    end
    preferences.min_by { |_language, quality, index| [ -quality, index ] }&.first || "en"
  end
end
