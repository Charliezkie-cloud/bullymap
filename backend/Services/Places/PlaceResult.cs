using backend.DTOs.Places;

namespace backend.Services.Places
{
  public class PlaceResult
  {
    private PlaceResult(
      PlaceFailure failure,
      PlaceResponseDto? place,
      IReadOnlyDictionary<string, string[]> errors)
    {
      Failure = failure;
      Place = place;
      Errors = errors;
    }

    public PlaceFailure Failure { get; }
    public PlaceResponseDto? Place { get; }
    public IReadOnlyDictionary<string, string[]> Errors { get; }

    public static PlaceResult Success(PlaceResponseDto place)
    {
      return new PlaceResult(
        PlaceFailure.None,
        place,
        new Dictionary<string, string[]>());
    }

    public static PlaceResult Success()
    {
      return new PlaceResult(
        PlaceFailure.None,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceResult Validation(IReadOnlyDictionary<string, string[]> errors)
    {
      return new PlaceResult(PlaceFailure.Validation, null, errors);
    }

    public static PlaceResult NotFound()
    {
      return new PlaceResult(
        PlaceFailure.NotFound,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceResult ReferenceConflict()
    {
      return new PlaceResult(
        PlaceFailure.ReferenceConflict,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceResult ConcurrencyConflict()
    {
      return new PlaceResult(
        PlaceFailure.ConcurrencyConflict,
        null,
        new Dictionary<string, string[]>());
    }

    public static PlaceResult StorageUnavailable()
    {
      return new PlaceResult(
        PlaceFailure.StorageUnavailable,
        null,
        new Dictionary<string, string[]>());
    }
  }
}
