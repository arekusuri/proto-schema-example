require_relative "lib/proto/user_pb"
require_relative "lib/proto/user_twirp"

# Create a Twirp client pointing at the running service
client = Demo::UserServiceClient.new("http://localhost:3000")

# Call the GetUser RPC
response = client.get_user(Demo::GetUserRequest.new(id: 1))

if response.error
  puts "Error: #{response.error.msg}"
else
  puts "Name: #{response.data.user.name}"
  puts "Age:  #{response.data.user.age}"
end
