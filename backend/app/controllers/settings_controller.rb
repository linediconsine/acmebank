class SettingsController < ApplicationController
  before_action :require_browser_login

  def show
  end

  def update
    language = params[:language]
    if LocaleResolver::SUPPORTED.include?(language) && @user.update(language: language)
      redirect_to settings_path, notice: I18n.t("settings.saved", locale: language)
    else
      @user.reload
      flash.now[:alert] = t("settings.save_failed")
      render :show, status: :unprocessable_entity
    end
  end
end
