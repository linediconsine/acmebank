class ErrorsController < ApplicationController
  rescue_from ActiveRecord::ActiveRecordError, with: :render_bilingual_fallback

  def show
    @status = error_status
    @message_key = case @status
    when 404 then "not_found"
    when 406 then "unsupported"
    when 422 then "rejected"
    else "generic"
    end
    render :show, layout: false, status: @status
  end

  private

  def error_status
    status = request.path_info.delete_prefix("/").to_i
    (400..599).cover?(status) ? status : 500
  end

  def render_bilingual_fallback(error)
    Rails.logger.error("Unable to resolve error page language: #{error.class}")
    file_status = [ 404, 406, 422, 500 ].include?(error_status) ? error_status : 500
    render file: Rails.public_path.join("#{file_status}.html"), layout: false, status: error_status
  end
end
