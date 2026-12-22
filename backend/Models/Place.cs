using NetTopologySuite.Geometries;

namespace backend.Models
{
  public class Place
  {
    public long Id { get; set; }
    public Guid PublicId { get; set; }
    public long? OwnerUserId { get; set; }
    public int CategoryId { get; set; }
    public string Name { get; set; } = string.Empty;
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
    public Point Geo { get; private set; } = null!;
    public string? LogoKey { get; set; }
    public string? Address { get; set; }
    public string? Phone { get; set; }
    public string? Email { get; set; }
    public DateTime? DeletedAt { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
    public byte[] RowVersion { get; set; } = [];

    public User? Owner { get; set; }
    public Category Category { get; set; } = null!;
    public ICollection<PlaceSubmission> PlaceSubmissions { get; set; } = new List<PlaceSubmission>();
    public ICollection<UserFavorite> Favorites { get; set; } = new List<UserFavorite>();
    public ICollection<UserPlaceView> PlaceViews { get; set; } = new List<UserPlaceView>();
  }
}
