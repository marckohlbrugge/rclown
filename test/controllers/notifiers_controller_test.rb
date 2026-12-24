require "test_helper"

class NotifiersControllerTest < ActionDispatch::IntegrationTest
  setup { @notifier = notifiers(:email_notifier) }

  test "index lists the notifiers and marks the disabled one" do
    get notifiers_url

    assert_response :success
    assert_select "li##{dom_id(@notifier)} a", "Email Alerts"
    assert_select "li##{dom_id(notifiers(:disabled_email_notifier))} .badge", "Disabled"
  end

  test "index shows a failed delivery that nothing followed" do
    @notifier.update!(last_failed_at: 1.hour.ago, last_error: "Net::ReadTimeout")

    get notifiers_url

    assert_select "li##{dom_id(@notifier)}", /Failed/
  end

  test "show renders every type" do
    %i[email_notifier slack_notifier webhook_notifier].each do |name|
      get notifier_url(notifiers(name))

      assert_response :success
      assert_select "button", "Send a test"
    end
  end

  test "edit shows the fields of the notifier's own type" do
    get edit_notifier_url(@notifier)

    assert_select "[data-value='Notifiers::Email']:not([hidden]) textarea", /admin@example.com/
    assert_select "[data-value='Notifiers::Slack'][hidden]"
  end

  test "new renders the form" do
    get new_notifier_url

    assert_select "form input[name='notifier[type]']", Notifier::NOTIFIER_TYPES.size
  end
end
