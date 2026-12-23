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

  def update_profile
    @user.assign_attributes(
      nickname: params[:nickname].to_s,
      leaderboard_visible: params[:leaderboard_visible] != "0"
    )
    if @user.save_unique
      redirect_to settings_path, notice: t("settings.profile_saved")
    else
      flash.now[:alert] = @user.errors.full_messages.to_sentence
      render :show, status: :unprocessable_entity
    end
  end
end
