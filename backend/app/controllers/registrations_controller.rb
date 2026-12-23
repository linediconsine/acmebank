class RegistrationsController < ApplicationController
  def new
  end

  def create
    email = params[:email]
    password = params[:password]
    @email = email if email.is_a?(String)
    unless email.is_a?(String) && password.is_a?(String)
      flash.now[:alert] = t("registrations.required")
      return render :new, status: :unprocessable_entity
    end

    user = User.new(email: email, password: password)
    if user.save
      redirect_to login_path, flash: { notice_key: "registrations.created" }
    else
      flash.now[:alert] = user.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    flash.now[:alert] = t("registrations.email_taken")
    render :new, status: :unprocessable_entity
  end
end
