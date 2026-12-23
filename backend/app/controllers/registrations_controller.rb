class RegistrationsController < ApplicationController
  def new
  end

  def create
    email = params[:email]
    password = params[:password]
    @email = email if email.is_a?(String)
    unless email.is_a?(String) && password.is_a?(String)
      flash.now[:alert] = "Email and password are required"
      return render :new, status: :unprocessable_entity
    end

    user = User.new(email: email, password: password)
    if user.save
      redirect_to login_path, notice: "Account created. Please sign in."
    else
      flash.now[:alert] = user.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    flash.now[:alert] = "Email has already been taken"
    render :new, status: :unprocessable_entity
  end
end
