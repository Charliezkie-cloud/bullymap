namespace backend.Services.Auth
{
  public enum AuthFailure
  {
    None,
    Validation,
    EmailAlreadyRegistered,
    InvalidCredentials
  }
}
