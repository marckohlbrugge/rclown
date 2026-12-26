module ApplicationCable
  class Connection < ActionCable::Connection::Base
    # The pages that open this connection set the cookie once the visitor is past sign-in (see Authentication).
    def connect
      reject_unauthorized_connection unless cookies.signed[:cable]
    end
  end
end
