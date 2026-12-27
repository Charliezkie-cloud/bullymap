namespace backend.Services.Places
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
