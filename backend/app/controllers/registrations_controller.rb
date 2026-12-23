class RegistrationsController < ApplicationController
  def new
    @leaderboard_visible = true
  end

  def create
    email, password, nickname = params.values_at(:email, :password, :nickname)
    @email = email if email.is_a?(String)
    @nickname = nickname if nickname.is_a?(String)
    # The checkbox sends "0" when unchecked; visible unless the player opted out.
    @leaderboard_visible = params[:leaderboard_visible] != "0"
    unless [ email, password, nickname ].all?(String)
      flash.now[:alert] = t("registrations.required")
      return render :new, status: :unprocessable_entity
    end

    user = User.new(email:, password:, nickname:, leaderboard_visible: @leaderboard_visible)
    if user.save_unique
      redirect_to login_path, flash: { notice_key: "registrations.created" }
    else
      flash.now[:alert] = user.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  end
end
