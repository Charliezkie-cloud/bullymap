namespace backend.Services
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
