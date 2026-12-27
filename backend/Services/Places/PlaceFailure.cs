namespace backend.Services
{
  public enum PlaceFailure
  {
    None,
    Validation,
    NotFound,
    ReferenceConflict,
    ConcurrencyConflict,
    StorageUnavailable
  }
}
