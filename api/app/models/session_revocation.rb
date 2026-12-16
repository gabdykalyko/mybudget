# frozen_string_literal: true

# devise-jwt's revocation strategy for User (Warden::JWTAuth::Interfaces::
# RevocationStrategy): a token is dead when it was signed out (JwtDenylist,
# one token) or when the person ended all their sessions since it was issued
# (User#revoke_sessions!, every token and every cookie session at once).
module SessionRevocation
  def self.jwt_revoked?(payload, user)
    JwtDenylist.jwt_revoked?(payload, user) || !user.jwt_current?(payload)
  end

  def self.revoke_jwt(payload, user)
    JwtDenylist.revoke_jwt(payload, user)
  end
end
