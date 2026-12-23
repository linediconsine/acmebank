module ApplicationHelper
  def game_translations
    english = I18n.t("game_ui", locale: :en)
    localized = I18n.t("game_ui", locale: I18n.locale, default: {})
    english.merge(localized)
  end
end
