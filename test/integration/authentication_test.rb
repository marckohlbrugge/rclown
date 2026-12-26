require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  VARIABLES = %w[HTTP_AUTH_USERNAME HTTP_AUTH_PASSWORD DISABLE_HTTP_AUTH]

  setup { @original_env = ENV.to_h.slice(*VARIABLES) }
  teardown { VARIABLES.each { |name| ENV[name] = @original_env[name] } }

  test "production without credentials refuses every request" do
    with_env({}) { in_production { get providers_path } }

    assert_response :service_unavailable
  end

  test "production with only one of the credentials refuses every request" do
    with_env("HTTP_AUTH_PASSWORD" => "secret") { in_production { get providers_path } }

    assert_response :service_unavailable
  end

  test "production runs open only when asked to" do
    with_env("DISABLE_HTTP_AUTH" => "true") { in_production { get providers_path } }

    assert_response :success
  end

  test "production with credentials asks for them" do
    with_env("HTTP_AUTH_USERNAME" => "admin", "HTTP_AUTH_PASSWORD" => "secret") do
      in_production do
        get providers_path
        assert_response :unauthorized

        get providers_path, headers: { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("admin", "secret") }
        assert_response :success
      end
    end
  end

  test "development runs open without credentials" do
    with_env({}) { get providers_path }

    assert_response :success
  end

  test "only a page past sign-in allows live updates" do
    with_env("HTTP_AUTH_USERNAME" => "admin", "HTTP_AUTH_PASSWORD" => "secret") do
      get providers_path
      assert_nil cookies[:cable]

      get providers_path, headers: { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("admin", "secret") }
      assert cookies[:cable].present?
    end
  end

  test "the job dashboard uses the same sign-in" do
    with_env("HTTP_AUTH_USERNAME" => "admin", "HTTP_AUTH_PASSWORD" => "secret") do
      get "/jobs"
      assert_response :unauthorized

      get "/jobs", headers: { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("admin", "wrong") }
      assert_response :unauthorized

      get "/jobs", headers: { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("admin", "secret") }
      assert_response :success
    end
  end

  test "production without credentials refuses the job dashboard" do
    with_env({}) { in_production { get "/jobs" } }

    assert_response :service_unavailable
  end

  test "a JSON body isn't parsed" do
    post providers_path, params: { provider: { name: "Sent as JSON" } }, as: :json

    assert_nil request.params.dig(:provider, :name)
  end

  private
    def with_env(values)
      VARIABLES.each { |name| ENV[name] = values[name] }
      yield
    end

    def in_production(&block)
      Rails.stub(:env, ActiveSupport::EnvironmentInquirer.new("production"), &block)
    end
end
