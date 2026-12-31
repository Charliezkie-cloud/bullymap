namespace backend.DTOs.Histories
{
  public class HistoryResponseDto
  {
    public Guid UserPublicId { get; set; }
    public Guid? PlacePublicId { get; set; }
    public string? MapboxId { get; set; }
    public DateTime FirstViewedAt { get; set; }
    public DateTime LastViewedAt { get; set; }
    public int ViewCount { get; set; }
    public DateTime UpdatedAt { get; set; }
    public DateTime? DeletedAt { get; set; }
    public string PlaceName { get; set; } = string.Empty;
    public string? PlaceAddress { get; set; }
    public decimal PlaceLatitude { get; set; }
    public decimal PlaceLongitude { get; set; }
    public string? PlacePhone { get; set; }
    public string? PlaceEmail { get; set; }
    public string? CategoryCode { get; set; }
    public Guid? OwnerUserId { get; set; }
  }
}
