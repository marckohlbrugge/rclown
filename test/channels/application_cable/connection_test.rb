require "test_helper"

class ApplicationCable::ConnectionTest < ActionCable::Connection::TestCase
  test "connects with the cookie that pages past sign-in set" do
    cookies.signed[:cable] = true

    assert_nothing_raised { connect }
  end

  test "refuses a connection without the cookie" do
    assert_reject_connection { connect }
  end

  test "refuses a cookie that isn't signed" do
    cookies[:cable] = "true"

    assert_reject_connection { connect }
  end
end
