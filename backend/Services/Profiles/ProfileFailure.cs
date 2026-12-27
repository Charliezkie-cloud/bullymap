namespace backend.Services.Profiles
{
  public enum ProfileFailure
  {
    None,
    Validation,
    Unauthorized,
    NotFound,
    EmailAlreadyRegistered,
    ConcurrencyConflict
  }
}
