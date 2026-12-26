module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :authenticate
    before_action :allow_cable
  end

  private

  # Browsers don't all send HTTP Basic credentials when they open a WebSocket, so every page past
  # sign-in hands out a cookie that ApplicationCable::Connection checks.
  def allow_cable
    cookies.signed[:cable] = { value: true, httponly: true, same_site: :strict } unless cookies.signed[:cable]
  end

  def authenticate
    return if http_auth_disabled?
    return require_http_auth_setup unless http_auth_configured?

    authenticate_or_request_with_http_basic do |username, password|
      ActiveSupport::SecurityUtils.secure_compare(username, http_auth_username) &
        ActiveSupport::SecurityUtils.secure_compare(password, http_auth_password)
    end
  end

  # Development and test run open. Production has to ask for it, so a missing variable can't expose the app.
  def http_auth_disabled?
    if Rails.env.production?
      ENV["DISABLE_HTTP_AUTH"] == "true"
    else
      !http_auth_configured?
    end
  end

  def require_http_auth_setup
    render plain: "Set HTTP_AUTH_USERNAME and HTTP_AUTH_PASSWORD to use Rclown.", status: :service_unavailable
  end

  def http_auth_configured?
    http_auth_username.present? && http_auth_password.present?
  end

  def http_auth_username
    ENV["HTTP_AUTH_USERNAME"]
  end

  def http_auth_password
    ENV["HTTP_AUTH_PASSWORD"]
  end
end
