namespace backend.Models
{
  public class UserFavorite
  {
    public long UserId { get; set; }
    public long PlaceId { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
    public DateTime? DeletedAt { get; set; }
    public byte[] RowVersion { get; set; } = [];

    public User User { get; set; } = null!;
    public Place Place { get; set; } = null!;
  }
}
