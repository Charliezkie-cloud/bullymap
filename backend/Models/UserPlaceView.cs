namespace backend.Models
{
  public class UserPlaceView
  {
    public long UserId { get; set; }
    public long PlaceId { get; set; }
    public DateTime FirstViewedAt { get; set; }
    public DateTime LastViewedAt { get; set; }
    public int ViewCount { get; set; } = 1;
    public DateTime UpdatedAt { get; set; }
    public DateTime? DeletedAt { get; set; }
    public byte[] RowVersion { get; set; } = [];

    public User User { get; set; } = null!;
    public Place Place { get; set; } = null!;
  }
}
