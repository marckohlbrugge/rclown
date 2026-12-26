# Be sure to restart your server when you modify this file.

# Rclown only takes form submissions. Rails would otherwise parse the JSON body of any request,
# and it does so before HTTP Basic Auth is checked.
ActionDispatch::Request.parameter_parsers = ActionDispatch::Request.parameter_parsers.except(:json)
