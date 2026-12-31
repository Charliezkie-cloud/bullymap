namespace backend.DTOs.Favorites
{
  public class CreateFavoriteRequestDto
  {
    public Guid? UserPublicId { get; set; }
    public Guid? PlacePublicId { get; set; }
    public string? MapboxId { get; set; }
    public string? PlaceName { get; set; }
    public string? PlaceAddress { get; set; }
    public decimal? PlaceLatitude { get; set; }
    public decimal? PlaceLongitude { get; set; }
  }
}
