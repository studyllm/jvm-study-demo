import java.util.ArrayList;
import java.util.List;

public class GcMapDemo {
    public static void main(String[] args) throws Exception {
        List<byte[]> hold = new ArrayList<>();
        for (int i = 0; i < 6000; i++) {
            byte[] shortLived = new byte[64 * 1024];
            shortLived[0] = 1;
            if (i % 200 == 0) {
                hold.add(new byte[16 * 1024]);
            }
        }
        System.out.println("done, held=" + hold.size());
    }
}
