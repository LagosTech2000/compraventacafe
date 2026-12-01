# Browser features the app may use (plan de gobernanza 8.7): the location
# for the map («Usar mi ubicación») and the camera for photos, only from the
# app itself; nothing else.
Rails.application.config.permissions_policy do |policy|
  policy.geolocation :self
  policy.camera :self
  policy.microphone :none
  policy.usb :none
  policy.payment :none
  policy.gyroscope :none
  policy.magnetometer :none
  policy.accelerometer :none
end
