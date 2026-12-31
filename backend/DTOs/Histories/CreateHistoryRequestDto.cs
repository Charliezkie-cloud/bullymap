namespace backend.DTOs.Histories
{
  public class CreateHistoryRequestDto
  {
    public Guid? PlacePublicId { get; set; }
    public Guid? UserPublicId { get; set; }
    public string? MapboxId { get; set; }
    public string? PlaceName { get; set; }
    public string? PlaceAddress { get; set; }
    public decimal? PlaceLatitude { get; set; }
    public decimal? PlaceLongitude { get; set; }
  }
}
